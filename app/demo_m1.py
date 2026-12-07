"""独立虚构演示库；不会覆盖默认库或已有业务。"""
import argparse
import json
import os
from pathlib import Path
from app.db import ROOT,connect,config
from app.seed import seed
from app.services.opening import save_opening,post_opening
from app.services.trade import create_document,transition

DAY='2026-12-05'

def run_demo():
    seed()
    with connect() as db:
        if config(db,'m1_demo_complete')=='1': return summary()
        if config(db,'opened')=='1' or db.execute('SELECT 1 FROM opening_balance LIMIT 1').fetchone():
            raise ValueError('该库已含期初或业务，不可重复灌入演示；请指定一个新的 --db 路径')
    save_opening({'obj_type':'stock','opening_date':'2026-12-01','product_id':1,'warehouse_id':1,'qty':'10','unit_cost':'10'},1)
    save_opening({'obj_type':'cash','opening_date':'2026-12-01','account_id':1,'amount':'1000'},1)
    post_opening(1)
    def doc(kind,items,**extra):
        data={'bill_date':DAY,'warehouse_id':1,'account_id':1,'partner_id':4 if kind.startswith('purchase') or kind=='payment' else 1,'remark':'测试-虚构M1演示',**extra}
        oid=create_document(kind,data,items,1)
        transition(kind,oid,'audit',1);transition(kind,oid,'post',1)
        return oid
    def item(qty,price,source=None):
        return [{'product_id':1,'qty':str(qty),'unit_price':str(price),**({'source_item_id':source} if source else {})}]
    def line(table,bid):
        with connect() as db: return db.execute(f'SELECT id FROM {table} WHERE bill_id=?',(bid,)).fetchone()[0]
    def alloc(table,bid,amount): return [{'target_type':table,'target_id':bid,'amount':str(amount)}]
    po=doc('purchase_order',item(20,20))
    pb=doc('purchase_bill',item(20,20,line('purchase_order_item',po)),source_bill_id=po)
    so=doc('sales_order',item(12,30))
    sb=doc('sales_bill',item(12,30,line('sales_order_item',so)),source_bill_id=so)
    doc('receipt',alloc('sales_bill',sb,200))
    doc('payment',alloc('purchase_bill',pb,250))
    doc('sales_return',item(3,0,line('sales_item',sb)),source_bill_id=sb)
    doc('purchase_return',item(4,0,line('purchase_item',pb)),source_bill_id=pb)
    doc('receipt',alloc('sales_bill',sb,70))
    doc('payment',alloc('purchase_bill',pb,70))
    result=summary()
    expected={'stock_qty':17.0,'stock_cost_cent':28333,'receivable_cent':0,'payable_cent':0,'account_cent':95000}
    if result!=expected: raise AssertionError(f'演示对账不平：{result}')
    with connect(True) as db: db.execute("INSERT INTO sys_config VALUES ('m1_demo_complete','1')")
    return result

def summary():
    with connect() as db:
        stock=db.execute('SELECT qty,total_cost_cent FROM stock WHERE product_id=1 AND warehouse_id=1').fetchone()
        ar=db.execute('SELECT COALESCE(SUM(balance_cent),0) FROM receivable').fetchone()[0]
        ap=db.execute('SELECT COALESCE(SUM(balance_cent),0) FROM payable').fetchone()[0]
        cash=db.execute('SELECT balance_cent FROM account_balance WHERE account_id=1').fetchone()[0]
        return {'stock_qty':stock['qty'],'stock_cost_cent':stock['total_cost_cent'],'receivable_cent':ar,'payable_cent':ap,'account_cent':cash}

if __name__=='__main__':
    parser=argparse.ArgumentParser(description='创建独立的虚构M1贸易闭环演示库')
    parser.add_argument('--db',default=str(ROOT/'data/m1-demo.sqlite3'))
    args=parser.parse_args()
    path=Path(args.db).expanduser().resolve()
    if path==(ROOT/'data/erp.sqlite3').resolve(): raise SystemExit('请使用独立演示库，不能覆盖默认M0库')
    os.environ['ERP_DB']=str(path)
    result=run_demo()
    print('虚构M1演示完成（金额单位：分）：')
    print(json.dumps(result,ensure_ascii=False,indent=2))
    print(f'数据库：{path}')
