import os
import secrets
import time
from fastapi import APIRouter,Request,HTTPException
from app.db import connect,config,audit
from app.security import COOKIE,current_user,csrf,hash_password,verify_password,token_hash
from app.services.opening import save_opening,post_opening,delete_opening
from app.services.masters import SPECS,ENUMS,lookup_table,save
from app.web import render,redirect
router=APIRouter()

@router.get('/')
def home(request:Request):
    user=current_user(request,'dashboard')
    with connect() as db:
        opened=config(db,'opened')=='1'
        counts={k:db.execute(f'SELECT count(*) FROM "{k}"').fetchone()[0] for k in ('product','partner','warehouse','opening_balance')}
    return render(request,'home.html',user,opened=opened,counts=counts)

@router.get('/stock')
def stock(request:Request):
    user=current_user(request,'stock')
    with connect() as db:
        rows=db.execute('''SELECT p.code,p.name,w.name warehouse,s.qty,s.avg_cost_cent,s.total_cost_cent FROM stock s JOIN product p ON p.id=s.product_id JOIN warehouse w ON w.id=s.warehouse_id ORDER BY p.code,w.code''').fetchall()
    return render(request,'stock.html',user,rows=rows)

@router.get('/finance')
def finance(request:Request):
    user=current_user(request,'finance')
    with connect() as db:
        receivable=db.execute('SELECT p.name,r.balance_cent FROM receivable r JOIN partner p ON p.id=r.partner_id').fetchall()
        payable=db.execute('SELECT p.name,r.balance_cent FROM payable r JOIN partner p ON p.id=r.partner_id').fetchall()
        accounts=db.execute('SELECT a.name,b.balance_cent FROM account a JOIN account_balance b ON b.account_id=a.id').fetchall()
    return render(request,'finance.html',user,receivable=receivable,payable=payable,accounts=accounts)

