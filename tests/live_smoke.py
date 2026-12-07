"""在单独终端启动服务后执行；只验证页面和草稿保存/删除，不正式开账。"""
import re
import httpx

with httpx.Client(base_url='http://127.0.0.1:8770',trust_env=False,follow_redirects=True) as c:
    def token(page): return re.search(r'name="csrf" value="([^"]+)"',page.text).group(1)
    assert c.get('/health').json()['status']=='ok'
    r=c.get('/login');csrf=token(r)
    r=c.post('/login',data={'csrf':csrf,'username':'admin','password':'TestAdmin!2026'})
    assert r.status_code==200 and '工作台' in r.text
    csrf=token(r)
    opening=c.get('/opening')
    assert '已开账：' not in opening.text and not re.search(r'action="/opening/\d+/delete"',opening.text), '仅允许在全新且无期初草稿的演示库运行'
    for path in ['/opening','/masters/product','/masters/partner','/masters/warehouse','/stock','/finance','/system','/static/style.css']:
        r=c.get(path);assert r.status_code==200,(path,r.status_code)
    assert c.post('/opening',data={'csrf':csrf,'obj_type':'cash','account_id':'1','opening_date':'2026-12-01','amount':'88.88'}).status_code==200
    r=c.get('/opening');assert '88.88' in r.text
    opening_id=re.search(r'action="/opening/(\d+)/delete"',r.text).group(1)
    assert c.post(f'/opening/{opening_id}/delete',data={'csrf':csrf}).status_code==200
    assert '88.88' not in c.get('/opening').text
    assert c.post('/logout',data={'csrf':csrf}).url.path=='/login'
    print('LIVE HTTP PASS: 8770启动、健康检查、登录、8个页面/资源、期初草稿保存/删除、退出；演示库保持未开账。')
