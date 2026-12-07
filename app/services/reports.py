from datetime import date
from app.db import config
from app.services.inventory import D

def filters(db,start=None,end=None):
    start=start or config(db,'opening_date');end=end or date.today().isoformat()
    try: start=date.fromisoformat(start).isoformat();end=date.fromisoformat(end).isoformat()
    except ValueError: raise ValueError('报表日期无效')
    if start>end: raise ValueError('开始日期不能晚于结束日期')
    return start,end

def report_data(db,start,end,partner_id=None,side='receivable',warehouse_id=None):
    if side not in ('receivable','payable'): raise ValueError('对账方向无效')
    stocks=[dict(r) for r in db.execute('''SELECT p.code,p.name,w.name warehouse,s.qty,s.avg_cost_cent,s.total_cost_cent FROM stock s JOIN product p ON p.id=s.product_id JOIN warehouse w ON w.id=s.warehouse_id WHERE (? IS NULL OR s.warehouse_id=?) ORDER BY p.code,w.code''',(warehouse_id,warehouse_id))]
    sales=[dict(r) for r in db.execute('''SELECT p.code,p.name,ROUND(SUM(x.qty),4) qty,SUM(x.amount_cent) amount_cent,SUM(x.cost_cent) cost_cent,SUM(x.amount_cent-x.cost_cent) profit_cent FROM (
        SELECT i.product_id,i.qty,i.amount_cent,i.cost_cent FROM sales_item i JOIN sales_bill b ON b.id=i.bill_id WHERE b.status='posted' AND b.bill_date BETWEEN ? AND ?
        UNION ALL SELECT i.product_id,-i.qty,-i.amount_cent,-i.cost_cent FROM sales_return_item i JOIN sales_return b ON b.id=i.bill_id WHERE b.status='posted' AND b.bill_date BETWEEN ? AND ?
        ) x JOIN product p ON p.id=x.product_id GROUP BY p.id ORDER BY p.code''',(start,end,start,end))]
    balances={}
    for kind in ('receivable','payable'):
        balances[kind]=[dict(r) for r in db.execute('''SELECT p.code,p.name,SUM(l.delta_cent) balance_cent FROM partner_ledger l JOIN partner p ON p.id=l.partner_id WHERE l.side=? AND l.bill_date<=? GROUP BY p.id ORDER BY p.code''',(kind,end))]
    statement=[];opening=0;balance=0
    if partner_id:
        partner=db.execute('SELECT name FROM partner WHERE id=?',(partner_id,)).fetchone()
        if not partner: raise ValueError('往来单位不存在')
        opening=db.execute('SELECT COALESCE(SUM(delta_cent),0) FROM partner_ledger WHERE partner_id=? AND side=? AND bill_date<?',(partner_id,side,start)).fetchone()[0]
        balance=opening
        rows=db.execute('''SELECT l.*,COALESCE((SELECT MAX(id) FROM audit_log a WHERE a.action='post' AND a.bill_type=l.bill_type AND a.bill_id=l.bill_id),0) sort_order FROM partner_ledger l WHERE partner_id=? AND side=? AND bill_date BETWEEN ? AND ? ORDER BY bill_date,sort_order,bill_type,bill_id''',(partner_id,side,start,end)).fetchall()
        for row in rows:
            balance+=row['delta_cent'];statement.append({**dict(row),'balance_cent':balance})
    return {'stocks':stocks,'sales':sales,**balances,'statement':statement,'statement_opening':opening,'statement_ending':balance}
