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

@router.get('/opening')
def opening(request:Request):
    user=current_user(request,'opening')
    with connect() as db:
        data={t:db.execute(f'SELECT * FROM "{t}" WHERE is_active=1 ORDER BY id').fetchall() for t in ('product','warehouse','partner','account')}
        rows=db.execute('''SELECT o.*,p.name product_name,w.name warehouse_name,pa.name partner_name,a.name account_name FROM opening_balance o LEFT JOIN product p ON p.id=o.product_id LEFT JOIN warehouse w ON w.id=o.warehouse_id LEFT JOIN partner pa ON pa.id=o.partner_id LEFT JOIN account a ON a.id=o.account_id ORDER BY o.id''').fetchall()
        opened=config(db,'opened')=='1';opening_date=config(db,'opening_date')
    return render(request,'opening.html',user,rows=rows,opened=opened,opening_date=opening_date,**data)

@router.post('/opening')
async def opening_save(request:Request):
    user=current_user(request,'opening');form=await request.form();csrf(request,form,user)
    save_opening(form,user['id']);return redirect('/opening')

@router.post('/opening/{oid}/delete')
async def opening_delete(request:Request,oid:int):
    user=current_user(request,'opening');form=await request.form();csrf(request,form,user)
    delete_opening(oid,user['id']);return redirect('/opening')

@router.post('/opening/post')
async def opening_post(request:Request):
    user=current_user(request,'opening');form=await request.form();csrf(request,form,user)
    post_opening(user['id']);return redirect('/opening')

