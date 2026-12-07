import re
import sqlite3
from concurrent.futures import ThreadPoolExecutor
import pytest
from fastapi.testclient import TestClient
from app.main import app
from app.seed import seed
from app.db import connect
from app.services.opening import post_opening,save_opening

@pytest.fixture
def client(tmp_path,monkeypatch):
    monkeypatch.setenv('ERP_DB',str(tmp_path/'test.sqlite3'))
    seed()
    with TestClient(app) as c: yield c

def csrf_token(response):
    return re.search(r'name="csrf" value="([^"]+)"',response.text).group(1)

def login(c,user='admin',password='TestAdmin!2026'):
    token=csrf_token(c.get('/login'))
    r=c.post('/login',data={'csrf':token,'username':user,'password':password},follow_redirects=False)
    assert r.status_code==303
    return csrf_token(c.get('/'))

def rowid(table,where='1=1'):
    with connect() as db: return db.execute(f'SELECT id FROM {table} WHERE {where} ORDER BY id LIMIT 1').fetchone()[0]

def opening_data(kind='stock',**kw):
    data={'obj_type':kind,'opening_date':'2026-12-01'}
    if kind=='stock': data.update(product_id=rowid('product'),warehouse_id=rowid('warehouse'),qty='10.5',unit_cost='12.34')
    elif kind=='cash': data.update(account_id=rowid('account'),amount='123.45')
    else: data.update(partner_id=rowid('partner',"partner_type='customer'" if kind=='receivable' else "partner_type='supplier'"),amount='456.78')
    data.update(kw);return data

def test_full_login_opening_flow(client):
    token=login(client)
    for kind in ('stock','receivable','payable','cash'):
        r=client.post('/opening',data={'csrf':token,**opening_data(kind)},follow_redirects=False)
        assert r.status_code==303,r.text
    assert '129.57' in client.get('/opening').text
    assert '测试-虚构温度传感器1' not in client.get('/stock').text
    assert client.post('/opening/post',data={'csrf':token},follow_redirects=False).status_code==303
    assert '129.57' in client.get('/stock').text
    assert '456.78' in client.get('/finance').text
    assert '123.45' in client.get('/finance').text
    with connect() as db:
        assert db.execute('SELECT qty,total_cost_cent FROM stock').fetchone()[:]==(10.5,12957)
        assert db.execute('SELECT count(*) FROM stock_ledger').fetchone()[0]==1
        assert db.execute("SELECT balance_cent FROM receivable").fetchone()[0]==45678
        assert db.execute("SELECT balance_cent FROM payable").fetchone()[0]==45678
        assert db.execute('PRAGMA foreign_key_check').fetchall()==[]
    assert client.post('/opening/post',data={'csrf':token}).status_code==400
    assert client.post('/opening',data={'csrf':token,**opening_data()}).status_code==400
    assert client.post('/opening/1/delete',data={'csrf':token}).status_code==400
    with connect(True) as db:
        with pytest.raises(sqlite3.IntegrityError): db.execute('UPDATE product SET cost_method=\'fifo\' WHERE id=1')

def test_permission_backend_and_csrf(client):
    token=login(client,'demo','TestUser!2026')
    for path in ('/opening','/system'): assert client.get(path).status_code==403
    assert client.post('/opening',data={'csrf':token,**opening_data()}).status_code==403
    assert client.post('/masters/unit',data={'name':'测试新单位'}).status_code==403
    assert '/opening' not in client.get('/').text
    assert client.post('/logout',data={'csrf':token},follow_redirects=False).status_code==303
    assert client.get('/stock',follow_redirects=False).status_code==303

def test_all_pages_and_master_crud(client):
    token=login(client)
    for path in ['/opening','/stock','/finance','/system']+['/masters/'+x for x in ('product','partner','warehouse','category','unit','department','employee','account','expense_subject','location')]:
        r=client.get(path);assert r.status_code==200,(path,r.text)
    data={'csrf':token,'code':'TEST-NEW','name':'测试-新增虚构型号','model':'TEST-NEW-X','material_type':'raw','purchase_price_cent':'1.23','retail_price_cent':'2.34','safety_stock':'2','ext_attrs':'{}'}
    assert client.post('/masters/product',data=data,follow_redirects=False).status_code==303
    pid=rowid('product',"code='TEST-NEW'")
    data.update(id=pid,name='测试-修改虚构型号')
    assert client.post('/masters/product',data=data,follow_redirects=False).status_code==303
    assert '测试-修改虚构型号' in client.get('/masters/product').text
    assert client.post(f'/masters/product/{pid}/deactivate',data={'csrf':token},follow_redirects=False).status_code==303
    with connect() as db: assert db.execute('SELECT is_active FROM product WHERE id=?',(pid,)).fetchone()[0]==0
    assert client.post('/masters/product',data={**data,'id':'','ext_attrs':'[]'}).status_code==400

@pytest.mark.parametrize('changes',[{'qty':'-1'},{'qty':'NaN'},{'qty':'0'},{'qty':'0.00001'},{'unit_cost':'0.001'},{'unit_cost':'Infinity'},{'product_id':'999999'},{'opening_date':'wrong'},{'qty':'1000000000','unit_cost':'1000000000'}])
def test_invalid_opening(client,changes):
    token=login(client)
    assert client.post('/opening',data={'csrf':token,**opening_data(**changes)}).status_code==400
    with connect() as db: assert db.execute('SELECT count(*) FROM opening_balance').fetchone()[0]==0

def test_replace_rounding_date_and_partner_validation(client):
    token=login(client)
    for qty in ['1','1.5']:
        assert client.post('/opening',data={'csrf':token,**opening_data(qty=qty,unit_cost='0.01')},follow_redirects=False).status_code==303
    with connect() as db:
        assert db.execute('SELECT count(*),amount_cent FROM opening_balance').fetchone()[:]==(1,2)
    assert client.post('/opening',data={'csrf':token,**opening_data('cash',opening_date='2026-12-02')}).status_code==400
    assert client.post('/opening',data={'csrf':token,**opening_data('payable',partner_id=rowid('partner',"partner_type='customer'"))}).status_code==400

def test_post_transaction_rolls_back(client):
    login(client)
    save_opening(opening_data(),1)
    save_opening(opening_data('cash'),1)
    with connect(True) as db: db.execute('UPDATE account SET is_active=0')
    with pytest.raises(ValueError): post_opening(1)
    with connect() as db:
        assert db.execute('SELECT count(*) FROM stock').fetchone()[0]==0
        assert db.execute('SELECT count(*) FROM stock_ledger').fetchone()[0]==0
        assert db.execute("SELECT value FROM sys_config WHERE key='opened'").fetchone()[0]=='0'

def test_concurrent_post_only_once(client):
    login(client);save_opening(opening_data(),1)
    def post():
        try: post_opening(1);return 'ok'
        except ValueError: return 'locked'
    with ThreadPoolExecutor(max_workers=2) as pool: results=list(pool.map(lambda _:post(),range(2)))
    assert sorted(results)==['locked','ok']
    with connect() as db: assert db.execute('SELECT count(*) FROM stock_ledger').fetchone()[0]==1

def test_permissions_change_applies_and_user_creation(client):
    token=login(client)
    with connect() as db:
        role=db.execute("SELECT id FROM role WHERE code='user'").fetchone()[0]
        dashboard=db.execute("SELECT id FROM permission WHERE code='dashboard'").fetchone()[0]
    assert client.post('/system/users',data={'csrf':token,'username':'test-new','password':'TestPassword!2026','role_id':role},follow_redirects=False).status_code==303
    assert client.post('/system/permissions',data={'csrf':token,'role_id':role,'permission_id':dashboard},follow_redirects=False).status_code==303
    seed()
    login(client,'test-new','TestPassword!2026')
    assert client.get('/').status_code==200
    assert client.get('/masters/product').status_code==403
    assert client.get('/stock').status_code==403

def test_seed_idempotent_and_no_plaintext_password(client):
    with connect() as db: before=db.execute('SELECT count(*) FROM product').fetchone()[0]
    seed()
    with connect() as db:
        assert db.execute('SELECT count(*) FROM product').fetchone()[0]==before
        password=db.execute("SELECT password_hash FROM user WHERE username='admin'").fetchone()[0]
        assert password.startswith('pbkdf2_sha256$') and 'TestAdmin' not in password

def test_auth_failures_expiry_and_xss(client):
    token=csrf_token(client.get('/login'))
    assert client.post('/login',data={'csrf':token,'username':'admin','password':'bad'}).status_code==401
    token=login(client)
    assert client.post('/masters/unit',data={'csrf':token,'name':'<script>alert(1)</script>'},follow_redirects=False).status_code==303
    page=client.get('/masters/unit')
    assert '&lt;script&gt;' in page.text and '<script>alert' not in page.text
    assert 'HttpOnly' in client.cookies.jar._cookies['testserver.local']['/']['erp_session']._rest
    with connect(True) as db: db.execute('UPDATE session SET expires_at=0')
    assert client.get('/',follow_redirects=False).status_code==303
