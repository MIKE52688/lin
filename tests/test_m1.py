from concurrent.futures import ThreadPoolExecutor
import pytest
from test_m0 import client,login
from app.db import connect,initialize
from app.services.opening import save_opening,post_opening
from app.services.trade import create_document,transition,target_balance
from app.services.reports import report_data
from app.services.inventory import D

DATE='2026-12-05'
@pytest.fixture
def trading(client):
    save_opening({'obj_type':'stock','opening_date':'2026-12-01','product_id':1,'warehouse_id':1,'qty':'10','unit_cost':'10'},1)
    save_opening({'obj_type':'cash','opening_date':'2026-12-01','account_id':1,'amount':'1000'},1)
    post_opening(1)
    return client

def data(kind,**kw):
    result={'bill_date':DATE,'warehouse_id':1,'account_id':1,'partner_id':4 if kind.startswith('purchase') or kind=='payment' else 1}
    result.update(kw);return result

def lines(qty='10',price='10',pid=1,source=None):
    row={'product_id':pid,'qty':str(qty),'unit_price':str(price)}
    if source: row['source_item_id']=source
    return [row]

def execute(kind,rows=None,**kw):
    oid=create_document(kind,data(kind,**kw),rows or [],1)
    transition(kind,oid,'audit',1);transition(kind,oid,'post',1)
    return oid

def first_line(table,oid):
    with connect() as db: return db.execute(f'SELECT id FROM {table} WHERE bill_id=?',(oid,)).fetchone()[0]

def balance(view,pid):
    with connect() as db:
        row=db.execute(f'SELECT balance_cent FROM {view} WHERE partner_id=?',(pid,)).fetchone()
        return row[0] if row else 0

def stock(wh=1,pid=1):
    with connect() as db:
        row=db.execute('SELECT qty,total_cost_cent FROM stock WHERE warehouse_id=? AND product_id=?',(wh,pid)).fetchone()
        return tuple(row) if row else (0,0)

def allocation(target,oid,amount): return [{'target_type':target,'target_id':oid,'amount':str(amount)}]

def test_purchase_sales_orders_settlement_and_reports(trading):
    po=execute('purchase_order',lines(20,20))
    assert stock()==(10,10000) and balance('payable',4)==0
    purchase=execute('purchase_bill',lines(20,999,source=first_line('purchase_order_item',po)),source_bill_id=po)
    assert stock()==(30,50000) and balance('payable',4)==40000
    so=execute('sales_order',lines(12,30))
    sale=execute('sales_bill',lines(12,999,source=first_line('sales_order_item',so)),source_bill_id=so)
    assert stock()==(18,30000) and balance('receivable',1)==36000
    execute('receipt',allocation('sales_bill',sale,200))
    execute('payment',allocation('purchase_bill',purchase,250))
    assert balance('receivable',1)==16000 and balance('payable',4)==15000
    execute('sales_return',lines(3,0,source=first_line('sales_item',sale)),source_bill_id=sale)
    assert stock()==(21,35000) and balance('receivable',1)==7000
    execute('purchase_return',lines(4,0,source=first_line('purchase_item',purchase)),source_bill_id=purchase)
    assert stock()==(17,28333) and balance('payable',4)==7000
    execute('receipt',allocation('sales_bill',sale,70));execute('payment',allocation('purchase_bill',purchase,70))
    assert balance('receivable',1)==balance('payable',4)==0
    with connect() as db:
        assert db.execute('SELECT balance_cent FROM account_balance WHERE account_id=1').fetchone()[0]==95000
        assert db.execute('SELECT received_qty FROM purchase_order_item WHERE bill_id=?',(po,)).fetchone()[0]==20
        assert db.execute('SELECT order_status FROM sales_order WHERE id=?',(so,)).fetchone()[0]=='complete'
        reports=report_data(db,'2026-12-01',DATE,1)
        assert reports['sales'][0]['qty']==9
        assert reports['sales'][0]['amount_cent']==27000
        assert reports['sales'][0]['cost_cent']==15000
        assert reports['statement_ending']==0
        assert db.execute('PRAGMA foreign_key_check').fetchall()==[]
        assert db.execute('PRAGMA integrity_check').fetchone()[0]=='ok'

def test_transfer_adjust_and_other_cost_conservation(trading):
    execute('transfer_bill',lines(3,999),to_warehouse_id=2)
    assert stock()==(7,7000) and stock(2)==(3,3000)
    execute('stock_adjust',lines(2,15),direction='in')
    assert stock()==(9,10000)
    execute('stock_adjust',lines(1,999),direction='out')
    assert stock()==(8,8889)
    execute('stock_other',lines(2,20),direction='in')
    execute('stock_other',lines(10,999),direction='out')
    assert stock()==(0,0)
    with connect() as db:
        ledger=db.execute('SELECT SUM(qty_in)-SUM(qty_out) FROM stock_ledger WHERE warehouse_id=1 AND product_id=1').fetchone()[0]
        assert ledger==0

def test_customer_and_supplier_refunds_after_full_settlement(trading):
    sale=execute('sales_bill',lines(4,30))
    execute('receipt',allocation('sales_bill',sale,120))
    execute('sales_return',lines(2,0,source=first_line('sales_item',sale)),source_bill_id=sale)
    assert balance('receivable',1)==-6000
    execute('payment',allocation('sales_bill',sale,60),partner_id=1,settlement_kind='refund')
    assert balance('receivable',1)==0
    purchase=execute('purchase_bill',lines(4,20))
    execute('payment',allocation('purchase_bill',purchase,80))
    execute('purchase_return',lines(1,0,source=first_line('purchase_item',purchase)),source_bill_id=purchase)
    assert balance('payable',4)==-2000
    execute('receipt',allocation('purchase_bill',purchase,20),partner_id=4,settlement_kind='refund')
    assert balance('payable',4)==0
    with connect() as db:
        assert db.execute('SELECT received_cent FROM sales_bill WHERE id=?',(sale,)).fetchone()[0]==6000
        assert db.execute('SELECT paid_cent FROM purchase_bill WHERE id=?',(purchase,)).fetchone()[0]==6000

def test_opening_ar_ap_partial_allocations_and_income_expense(client):
    for kind,partner in [('receivable',1),('payable',4)]:
        save_opening({'obj_type':kind,'opening_date':'2026-12-01','partner_id':partner,'amount':'100'},1)
    save_opening({'obj_type':'cash','opening_date':'2026-12-01','account_id':1,'amount':'500'},1);post_opening(1)
    with connect() as db:
        ar=db.execute("SELECT id FROM opening_balance WHERE obj_type='receivable'").fetchone()[0]
        ap=db.execute("SELECT id FROM opening_balance WHERE obj_type='payable'").fetchone()[0]
    execute('receipt',allocation('opening_balance',ar,40));execute('payment',allocation('opening_balance',ap,30))
    assert balance('receivable',1)==6000 and balance('payable',4)==7000
    execute('income_expense',direction='income',subject_id=1,amount='50')
    execute('income_expense',direction='expense',subject_id=1,amount='20')
    with connect() as db: assert db.execute('SELECT balance_cent FROM account_balance WHERE account_id=1').fetchone()[0]==54000

@pytest.mark.parametrize('kind,extra',[('sales_bill',{}),('purchase_return',{}),('transfer_bill',{'to_warehouse_id':2}),('stock_adjust',{'direction':'out'}),('stock_other',{'direction':'out'})])
def test_insufficient_stock_rollback(trading,kind,extra):
    if kind=='purchase_return':
        source=execute('purchase_bill',lines(20,20));extra.update(source_bill_id=source)
        # 原单可退20，但其他出库先消耗28，仅余2。
        execute('stock_other',lines(28,0),direction='out')
        rows=lines(3,0,source=first_line('purchase_item',source))
    else: rows=lines(11,20)
    oid=create_document(kind,data(kind,**extra),rows,1);transition(kind,oid,'audit',1)
    before=stock()
    with connect() as db: count=db.execute('SELECT count(*) FROM stock_ledger').fetchone()[0]
    with pytest.raises(ValueError,match='库存不足'): transition(kind,oid,'post',1)
    assert stock()==before
    with connect() as db:
        assert db.execute('SELECT count(*) FROM stock_ledger').fetchone()[0]==count
        assert db.execute(f'SELECT status FROM {kind} WHERE id=?',(oid,)).fetchone()[0]=='audited'

def test_multi_line_late_failure_rolls_back_all(trading):
    rows=lines(3,30)+lines(1,30,pid=2)
    oid=create_document('sales_bill',data('sales_bill'),rows,1);transition('sales_bill',oid,'audit',1)
    with pytest.raises(ValueError,match='库存不足'): transition('sales_bill',oid,'post',1)
    assert stock()==(10,10000) and balance('receivable',1)==0
    with connect() as db: assert db.execute('SELECT count(*) FROM stock_ledger').fetchone()[0]==1

def test_order_split_oversubscription_and_no_repeat_post(trading):
    po=execute('purchase_order',lines(10,20));source=first_line('purchase_order_item',po)
    docs=[create_document('purchase_bill',data('purchase_bill',source_bill_id=po),lines(6,0,source=source),1) for _ in range(2)]
    for oid in docs: transition('purchase_bill',oid,'audit',1)
    transition('purchase_bill',docs[0],'post',1)
    with pytest.raises(ValueError,match='剩余'): transition('purchase_bill',docs[1],'post',1)
    with pytest.raises(ValueError,match='重复'): transition('purchase_bill',docs[0],'post',1)
    assert stock()==(16,22000) and balance('payable',4)==12000

def test_overreturn_and_source_partner_validation(trading):
    sale=execute('sales_bill',lines(4,30));sid=first_line('sales_item',sale)
    execute('sales_return',lines(3,0,source=sid),source_bill_id=sale)
    with pytest.raises(ValueError,match='剩余'): create_document('sales_return',data('sales_return',source_bill_id=sale),lines(2,0,source=sid),1)
    with pytest.raises(ValueError,match='往来单位'): create_document('sales_return',data('sales_return',source_bill_id=sale,partner_id=2),lines(1,0,source=sid),1)
    with pytest.raises(ValueError,match='关联原'): create_document('sales_return',data('sales_return'),lines(1,0),1)

@pytest.mark.parametrize('bad',[{'amount':'31'},{'amount':'-1'},{'amount':'NaN'},{'amount':'0.001'},{'target_type':'purchase_bill'},{'target_id':9999}])
def test_bad_allocations(trading,bad):
    sale=execute('sales_bill',lines(1,30));alloc=allocation('sales_bill',sale,10)[0];alloc.update(bad)
    with pytest.raises(ValueError): create_document('receipt',data('receipt'),[alloc],1)
    assert balance('receivable',1)==3000

def test_payment_cash_limit_and_allocations_rechecked(trading):
    purchase=execute('purchase_bill',lines(100,20))
    oid=create_document('payment',data('payment'),allocation('purchase_bill',purchase,1500),1);transition('payment',oid,'audit',1)
    with pytest.raises(ValueError,match='账户余额不足'): transition('payment',oid,'post',1)
    sale=execute('sales_bill',lines(2,30))
    docs=[create_document('receipt',data('receipt'),allocation('sales_bill',sale,40),1) for _ in range(2)]
    for doc in docs: transition('receipt',doc,'audit',1)
    transition('receipt',docs[0],'post',1)
    with pytest.raises(ValueError,match='超过剩余'): transition('receipt',docs[1],'post',1)
    assert balance('receivable',1)==2000

def test_concurrent_oversell_one_success(trading):
    docs=[create_document('sales_bill',data('sales_bill'),lines(8,30),1) for _ in range(2)]
    for oid in docs: transition('sales_bill',oid,'audit',1)
    def run(oid):
        try: transition('sales_bill',oid,'post',1);return 'ok'
        except ValueError: return 'blocked'
    with ThreadPoolExecutor(2) as pool: results=list(pool.map(run,docs))
    assert sorted(results)==['blocked','ok']
    assert stock()==(2,2000) and balance('receivable',1)==24000

def test_backdate_and_cancel_state_guards(trading):
    sale=execute('sales_bill',lines(1,30))
    with pytest.raises(ValueError): transition('sales_bill',sale,'cancel',1)
    oid=create_document('sales_bill',data('sales_bill',bill_date='2026-12-04'),lines(1,30),1)
    transition('sales_bill',oid,'audit',1)
    with pytest.raises(ValueError,match='最近'): transition('sales_bill',oid,'post',1)
    transition('sales_bill',oid,'cancel',1)
    with pytest.raises(ValueError): transition('sales_bill',oid,'post',1)

def test_http_form_workflow_pages_reports_and_permissions(trading):
    token=login(trading)
    r=trading.post('/trade/purchase_order',data={'csrf':token,**data('purchase_order'),'product_id':'1','qty':'3','unit_price':'20','source_item_id':''},follow_redirects=False)
    assert r.status_code==303,r.text
    url=r.headers['location']
    assert trading.get(url).status_code==200
    assert trading.post(url+'/audit',data={'csrf':token},follow_redirects=False).status_code==303
    assert trading.post(url+'/post',data={'csrf':token},follow_redirects=False).status_code==303
    oid=int(url.rsplit('/',1)[1])
    r=trading.get(f'/trade/purchase_bill/new?source={oid}')
    assert r.status_code==200 and 'value="3.0"' in r.text
    for kind in ['purchase_order','purchase_bill','purchase_return','sales_order','sales_bill','sales_return','transfer_bill','stock_adjust','stock_other','receipt','payment','income_expense']:
        assert trading.get('/trade/'+kind).status_code==200
        assert trading.get('/trade/'+kind+'/new').status_code==200
    assert trading.get('/reports?partner_id=&warehouse_id=').status_code==200
    assert trading.get('/reports?partner_id=1&side=receivable').status_code==200
    for name in ['stocks','sales','receivable','payable','statement']:
        r=trading.get('/reports/export/'+name+'?partner_id=1');assert r.status_code==200
        assert r.content.startswith(b'\xef\xbb\xbf')
    assert trading.post('/trade/sales_bill',data=data('sales_bill')).status_code==403
    login(trading,'demo','TestUser!2026')
    assert trading.get('/trade/purchase_order').status_code==403
    assert trading.get('/reports').status_code==403

def test_migration_idempotence_preserves_data(trading):
    execute('sales_bill',lines(2,30));initialize();initialize()
    assert stock()==(8,8000) and balance('receivable',1)==6000
    with connect() as db:
        assert db.execute("SELECT count(*) FROM sqlite_master WHERE type='table'").fetchone()[0]==74

def test_fractional_partial_fulfillment_and_return_cost_residuals(trading):
    # 来源总额按分分摊，最后一笔消除尾差，退货成本累计不能超原出库成本。
    po=execute('purchase_order',lines('1.5','0.01',pid=2));source=first_line('purchase_order_item',po)
    for _ in range(3): execute('purchase_bill',lines('0.5',0,pid=2,source=source),source_bill_id=po)
    assert stock(pid=2)==(1.5,2)
    sale=execute('sales_bill',lines('1.5','0.03',pid=2));source=first_line('sales_item',sale)
    for _ in range(3): execute('sales_return',lines('0.5',0,pid=2,source=source),source_bill_id=sale)
    assert stock(pid=2)==(1.5,2) and balance('receivable',1)==0
    with connect() as db:
        assert db.execute('SELECT SUM(amount_cent) FROM purchase_item WHERE product_id=2').fetchone()[0]==2
        assert db.execute('SELECT SUM(cost_cent) FROM sales_return_item WHERE product_id=2').fetchone()[0]==2

def test_multi_invoice_and_date_filtered_statement_balances(trading):
    first=execute('sales_bill',lines(2,30),bill_date='2026-12-03')
    second=execute('sales_bill',lines(1,40),bill_date='2026-12-04')
    execute('receipt',allocation('sales_bill',first,60)+allocation('sales_bill',second,20))
    assert balance('receivable',1)==2000
    with connect() as db:
        report=report_data(db,'2026-12-04',DATE,1)
        assert report['statement_opening']==6000
        assert report['statement_ending']==2000
        assert len(report['statement'])==2
        report=report_data(db,'2026-12-01','2026-12-04',1)
        assert report['statement_ending']==10000
        assert report['receivable'][0]['balance_cent']==10000


def test_insufficient_transfer_target_or_inactive_rolls_back(trading):
    oid=create_document('transfer_bill',data('transfer_bill',to_warehouse_id=2),lines(3,0),1)
    transition('transfer_bill',oid,'audit',1)
    with connect(True) as db: db.execute('UPDATE warehouse SET is_active=0 WHERE id=2')
    with pytest.raises(ValueError,match='停用'): transition('transfer_bill',oid,'post',1)
    assert stock()==(10,10000) and stock(2)==(0,0)
