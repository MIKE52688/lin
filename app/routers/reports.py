from decimal import Decimal
import csv
import io
from fastapi import APIRouter,Request
from fastapi.responses import Response
from app.db import connect
from app.security import current_user
from app.web import render
from app.services.reports import filters,report_data
from app.services.trade import integer
router=APIRouter()

@router.get('/reports')
def reports(request:Request,start:str|None=None,end:str|None=None,partner_id:str|None=None,side:str='receivable',warehouse_id:str|None=None):
    user=current_user(request,'reports')
    partner_id=integer(partner_id,optional=True);warehouse_id=integer(warehouse_id,optional=True)
    with connect() as db:
        start,end=filters(db,start,end)
        data=report_data(db,start,end,partner_id,side,warehouse_id)
        partners=db.execute('SELECT id,name FROM partner ORDER BY id').fetchall()
        warehouses=db.execute('SELECT id,name FROM warehouse ORDER BY id').fetchall()
    return render(request,'reports.html',user,start=start,end=end,partner_id=partner_id,side=side,warehouse_id=warehouse_id,partners=partners,warehouses=warehouses,**data)

@router.get('/reports/export/{name}')
def export(request:Request,name:str,start:str|None=None,end:str|None=None,partner_id:str|None=None,side:str='receivable',warehouse_id:str|None=None):
    current_user(request,'reports')
    partner_id=integer(partner_id,optional=True);warehouse_id=integer(warehouse_id,optional=True)
    if name not in ('stocks','sales','receivable','payable','statement'): raise ValueError('报表不存在')
    with connect() as db:
        start,end=filters(db,start,end);data=report_data(db,start,end,partner_id,side,warehouse_id)
    output=io.StringIO();writer=csv.writer(output)
    columns={'stocks':[('code','编号'),('name','商品'),('warehouse','仓库'),('qty','数量'),('avg_cost_cent','平均成本（元）'),('total_cost_cent','总成本（元）')],'sales':[('code','编号'),('name','商品'),('qty','净销售数量'),('amount_cent','净销售额（元）'),('cost_cent','净销售成本（元）'),('profit_cent','毛利（元）')],'receivable':[('code','编号'),('name','客户'),('balance_cent','应收余额（元）')],'payable':[('code','编号'),('name','供应商'),('balance_cent','应付余额（元）')],'statement':[('bill_date','日期'),('bill_no','单号'),('bill_type','类型'),('delta_cent','增减（元）'),('balance_cent','余额（元）')]}[name]
    writer.writerow([x[1] for x in columns])
    if name=='statement': writer.writerow([start,'区间期初','', '', f'{Decimal(data["statement_opening"])/100:.2f}'])
    for row in data[name]:
        values=[]
        for key,_ in columns:
            value=f'{Decimal(row[key])/100:.2f}' if key.endswith('_cent') else row[key]
            # 文本防CSV公式注入。金额、数量保留数值语义。
            if not key.endswith('_cent') and key!='qty' and isinstance(value,str) and value[:1] in ('=','+','-','@','\t','\r'): value="'"+value
            values.append(value)
        writer.writerow(values)
    return Response('\ufeff'+output.getvalue(),media_type='text/csv; charset=utf-8',headers={'Content-Disposition':f'attachment; filename="{name}.csv"'})
