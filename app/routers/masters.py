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

@router.get('/masters/{table}')
def masters(request:Request,table:str,edit:int|None=None):
    user=current_user(request,'masters')
    if table not in SPECS: raise HTTPException(404)
    with connect() as db:
        rows=db.execute(f'SELECT * FROM "{table}" ORDER BY id DESC LIMIT 200').fetchall()
        record=dict(db.execute(f'SELECT * FROM "{table}" WHERE id=?',(edit,)).fetchone() or {}) if edit else {}
        options={k:db.execute(f'SELECT id,name FROM "{lookup_table(table,k)}" ORDER BY id').fetchall() for k in SPECS[table][1] if k.endswith('_id')}
    return render(request,'masters.html',user,table=table,title=SPECS[table][0],fields=SPECS[table][1],rows=rows,record=record,options=options,enums=ENUMS)

@router.post('/masters/{table}')
async def save_master(request:Request,table:str):
    user=current_user(request,'masters');form=await request.form();csrf(request,form,user)
    if table not in SPECS: raise HTTPException(404)
    oid=int(form['id']) if form.get('id') else None
    with connect(True) as db: save(db,table,form,user['id'],oid)
    return redirect('/masters/'+table)

@router.post('/masters/{table}/{oid}/deactivate')
async def deactivate(request:Request,table:str,oid:int):
    user=current_user(request,'masters');form=await request.form();csrf(request,form,user)
    if table not in SPECS: raise HTTPException(404)
    with connect(True) as db:
        cols={r['name'] for r in db.execute(f'PRAGMA table_info("{table}")')}
        if 'is_active' not in cols: raise ValueError('该字典保留引用，不提供删除或停用')
        # 已录期初的对象先删除对应草稿；开账后保留历史引用，允许停用。
        if config(db,'opened')!='1' and table in ('product','partner','warehouse','account'):
            if db.execute(f'SELECT 1 FROM opening_balance WHERE {table}_id=?',(oid,)).fetchone(): raise ValueError('该资料已有期初草稿，请先删除对应期初')
        db.execute(f'UPDATE "{table}" SET is_active=0 WHERE id=?',(oid,));audit(db,user['id'],'deactivate',table,oid)
    return redirect('/masters/'+table)

