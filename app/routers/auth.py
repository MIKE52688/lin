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

@router.get('/health')
def health():
    with connect() as db: db.execute('SELECT 1').fetchone()
    return {'status':'ok','stage':'M1','test_data_only':True}

@router.get('/login')
def login_page(request:Request):
    token=secrets.token_urlsafe(32)
    response=render(request,'login.html',login_csrf=token)
    response.set_cookie('login_csrf',token,httponly=True,samesite='strict',max_age=600)
    return response

@router.post('/login')
async def login(request:Request):
    form=await request.form()
    if not secrets.compare_digest(str(form.get('csrf','')),request.cookies.get('login_csrf','')) or not form.get('csrf'):
        raise HTTPException(403,'请刷新登录页')
    username=str(form.get('username',''))[:100];password=str(form.get('password',''))
    if len(password)>256: raise ValueError('密码过长')
    with connect(True) as db:
        # 失败次数来自持久审计日志，重启不会重置；每账号5分钟最多10次。
        failures=db.execute("SELECT count(*) FROM audit_log WHERE action='login_failed' AND detail=? AND created_at>datetime('now','-5 minutes')",(username,)).fetchone()[0]
        if failures>=10: raise HTTPException(429,'登录失败过多，请5分钟后再试')
        row=db.execute('SELECT * FROM user WHERE username=? AND is_active=1',(username,)).fetchone()
        if not row or not verify_password(password,row['password_hash']):
            audit(db,None,'login_failed',detail=username)
            response=render(request,'login.html',login_csrf=request.cookies.get('login_csrf',''),error='用户名或密码错误')
            response.status_code=401
            return response
        token=secrets.token_urlsafe(32);ct=secrets.token_urlsafe(32)
        db.execute('DELETE FROM session WHERE expires_at<=?',(int(time.time()),))
        db.execute('DELETE FROM session WHERE token_hash=?',(token_hash(request.cookies.get(COOKIE,'')),))
        db.execute('INSERT INTO session VALUES (?,?,?,?)',(token_hash(token),row['id'],ct,int(time.time())+28800))
        audit(db,row['id'],'login')
    response=redirect('/')
    response.set_cookie(COOKIE,token,httponly=True,samesite='strict',max_age=28800,secure=os.environ.get('ERP_SECURE_COOKIE')=='1')
    response.delete_cookie('login_csrf')
    return response

@router.post('/logout')
async def logout(request:Request):
    user=current_user(request);form=await request.form();csrf(request,form,user)
    with connect(True) as db: db.execute('DELETE FROM session WHERE token_hash=?',(token_hash(request.cookies.get(COOKIE,'')),))
    response=redirect('/login');response.delete_cookie(COOKIE);return response

