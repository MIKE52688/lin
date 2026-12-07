"""仅在新的空期初测试库上运行。以真实HTTP表单走完整贸易闭环。"""
import re
import httpx

with httpx.Client(base_url='http://127.0.0.1:8770',trust_env=False,follow_redirects=True) as c:
    def token(r): return re.search(r'name="csrf" value="([^"]+)"',r.text).group(1)
    r=c.get('/login');ct=token(r)
    r=c.post('/login',data={'csrf':ct,'username':'admin','password':'TestAdmin!2026'})
    assert r.status_code==200;ct=token(r)
    page=c.get('/opening')
    assert '已开账：' not in page.text and not re.search(r'action="/opening/\d+/delete"',page.text),'须使用新的隔离测试库'
    assert c.post('/opening',data={'csrf':ct,'obj_type':'cash','account_id':1,'opening_date':'2026-12-01','amount':'1000'}).status_code==200
    assert c.post('/opening/post',data={'csrf':ct}).status_code==200
    def doc(kind,extra):
        form={'csrf':ct,'bill_date':'2026-12-05','warehouse_id':'1','account_id':'1','partner_id':'4' if kind.startswith('purchase') or kind=='payment' else '1',**extra}
        r=c.post('/trade/'+kind,data=form)
        assert r.status_code==200,(kind,r.text)
        path=r.url.path
        assert re.fullmatch('/trade/'+kind+r'/\d+',path),path
        assert c.post(path+'/audit',data={'csrf':ct}).status_code==200
        assert c.post(path+'/post',data={'csrf':ct}).status_code==200
        return int(path.rsplit('/',1)[1])
    def item(qty,price): return {'product_id':'1','qty':str(qty),'unit_price':str(price),'source_item_id':''}
    def from_source(kind,source,qty,price):
        r=c.get(f'/trade/{kind}/new?source={source}')
        assert r.status_code==200
        sid=re.search(r'name="source_item_id" value="(\d+)"',r.text).group(1)
        return {**item(qty,price),'source_bill_id':str(source),'source_item_id':sid}
    po=doc('purchase_order',item(3,20))
    pb=doc('purchase_bill',from_source('purchase_bill',po,3,20))
    so=doc('sales_order',item(2,30))
    sb=doc('sales_bill',from_source('sales_bill',so,2,30))
    sr=doc('sales_return',from_source('sales_return',sb,1,0))
    pr=doc('purchase_return',from_source('purchase_return',pb,1,0))
    receipt=doc('receipt',{'target':f'sales_bill:{sb}','allocation_amount':'30'})
    payment=doc('payment',{'target':f'purchase_bill:{pb}','allocation_amount':'40'})
    for kind,oid in [('purchase_order',po),('purchase_bill',pb),('sales_order',so),('sales_bill',sb),('sales_return',sr),('purchase_return',pr),('receipt',receipt),('payment',payment)]:
        assert c.get(f'/trade/{kind}/{oid}').status_code==200
    report=c.get('/reports?partner_id=1&start=2026-12-01&end=2026-12-05')
    assert report.status_code==200
    csv=c.get('/reports/export/sales?start=2026-12-01&end=2026-12-05').text
    assert '30.00,20.00,10.00' in csv,csv
    # 此时库存1只；创建2只销售草稿，实际过账应拦截。
    r=c.post('/trade/sales_bill',data={'csrf':ct,'bill_date':'2026-12-05','warehouse_id':'1','partner_id':'1',**item(2,30)})
    path=r.url.path;assert c.post(path+'/audit',data={'csrf':ct}).status_code==200
    r=c.post(path+'/post',data={'csrf':ct});assert r.status_code==400 and '库存不足' in r.text
    print('LIVE M1 PASS：登录→期初→采购订单→进货→销售订单→销售→双向退货→收付款→报表/CSV；库存不足真实HTTP拦截。')
