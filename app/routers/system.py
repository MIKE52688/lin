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

@router.get('/system')
def system(request:Request):
    user=current_user(request,'system')
    with connect() as db:
        users=db.execute('SELECT u.id,u.username,u.is_active,r.name role FROM user u JOIN role r ON r.id=u.role_id').fetchall()
        roles=db.execute('SELECT * FROM role').fetchall();permissions=db.execute('SELECT * FROM permission').fetchall()
        grants={(r['role_id'],r['permission_id']) for r in db.execute('SELECT * FROM role_permission')}
        logs=db.execute('SELECT * FROM audit_log ORDER BY id DESC LIMIT 50').fetchall()
    return render(request,'system.html',user,users=users,roles=roles,permissions=permissions,grants=grants,logs=logs)

@router.post('/system/users')
async def create_user(request:Request):
    user=current_user(request,'system');form=await request.form();csrf(request,form,user)
    username=str(form.get('username','')).strip();password=str(form.get('password',''))
    if not 1<=len(username)<=80 or not 10<=len(password)<=256: raise ValueError('用户名1至80字符，密码10至256字符')
    with connect(True) as db:
        role=db.execute('SELECT id FROM role WHERE id=?',(form.get('role_id'),)).fetchone()
        if not role: raise ValueError('角色不存在')
        oid=db.execute('INSERT INTO user(username,password_hash,role_id) VALUES (?,?,?)',(username,hash_password(password),role['id'])).lastrowid
        audit(db,user['id'],'create_user','user',oid)
    return redirect('/system')

@router.post('/system/permissions')
async def permissions_save(request:Request):
    user=current_user(request,'system');form=await request.form();csrf(request,form,user)
    with connect(True) as db:
        role=db.execute('SELECT * FROM role WHERE id=?',(form.get('role_id'),)).fetchone()
        if not role or role['code']=='admin': raise ValueError('管理员权限固定，避免锁死；请选择普通用户角色')
        chosen=form.getlist('permission_id')
        valid={str(r[0]) for r in db.execute('SELECT id FROM permission')}
        if not set(chosen)<=valid: raise ValueError('无效权限')
        db.execute('DELETE FROM role_permission WHERE role_id=?',(role['id'],))
        for pid in set(chosen): db.execute('INSERT INTO role_permission VALUES (?,?)',(role['id'],pid))
        audit(db,user['id'],'change_permissions','role',role['id'],','.join(chosen))
    return redirect('/system')
