import hashlib
import hmac
import secrets
import time
from fastapi import HTTPException
from app.db import connect
COOKIE='erp_session'

def hash_password(password):
    salt=secrets.token_hex(16)
    digest=hashlib.pbkdf2_hmac('sha256',password.encode(),salt.encode(),600000).hex()
    return f'pbkdf2_sha256$600000${salt}${digest}'

def verify_password(password,encoded):
    try:
        _,rounds,salt,digest=encoded.split('$')
        check=hashlib.pbkdf2_hmac('sha256',password.encode(),salt.encode(),int(rounds)).hex()
        return hmac.compare_digest(check,digest)
    except (ValueError,TypeError):
        return False

def token_hash(token):
    return hashlib.sha256(token.encode()).hexdigest()

def current_user(request,permission=None):
    with connect() as db:
        row=db.execute('''SELECT u.*,r.code role_code,s.csrf_token FROM session s
            JOIN user u ON u.id=s.user_id JOIN role r ON r.id=u.role_id
            WHERE s.token_hash=? AND s.expires_at>? AND u.is_active=1''',
            (token_hash(request.cookies.get(COOKIE,'')),int(time.time()))).fetchone()
        if row is None:
            raise HTTPException(303,headers={'Location':'/login'})
        user=dict(row)
        user['permissions']={r[0] for r in db.execute('''SELECT p.code FROM permission p JOIN role_permission rp
            ON rp.permission_id=p.id WHERE rp.role_id=?''',(user['role_id'],))}
    if permission and permission not in user['permissions']:
        raise HTTPException(403,'没有此菜单的访问权限')
    return user

def csrf(request,form,user):
    if not hmac.compare_digest(str(form.get('csrf','')),user['csrf_token']):
        raise HTTPException(403,'表单已失效，请刷新后重试')
