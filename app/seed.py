"""显式执行的虚构测试数据种子；不随服务启动自动创建测试账户。"""
import os
from app.db import initialize,connect
from app.security import hash_password
PERMISSIONS={'dashboard':'首页','masters':'基础资料','opening':'期初开账','stock':'库存查询','finance':'期初往来与账户','system':'用户与菜单权限','trade':'贸易单据','reports':'基础报表'}

def seed():
    initialize()
    with connect(True) as db:
        new_roles={code for code in ('admin','user') if not db.execute('SELECT 1 FROM role WHERE code=?',(code,)).fetchone()}
        for code,name in [('admin','管理员'),('user','普通用户')]:
            db.execute('INSERT OR IGNORE INTO role(code,name) VALUES (?,?)',(code,name))
        for code,name in PERMISSIONS.items():
            db.execute('INSERT OR IGNORE INTO permission(code,name) VALUES (?,?)',(code,name))
        for role,perms in [('admin',PERMISSIONS),('user',['dashboard','masters','stock','finance'])]:
            rid=db.execute('SELECT id FROM role WHERE code=?',(role,)).fetchone()[0]
            if role not in new_roles: continue
            for perm in perms:
                db.execute('INSERT OR IGNORE INTO role_permission SELECT ?,id FROM permission WHERE code=?',(rid,perm))
        for username,role,pwd in [('admin','admin',os.environ.get('ERP_ADMIN_PASSWORD','TestAdmin!2026')),('demo','user',os.environ.get('ERP_DEMO_PASSWORD','TestUser!2026'))]:
            rid=db.execute('SELECT id FROM role WHERE code=?',(role,)).fetchone()[0]
            db.execute('INSERT OR IGNORE INTO user(username,password_hash,role_id) VALUES (?,?,?)',(username,hash_password(pwd),rid))
        for name in ['测试-只','测试-米','测试-套']: db.execute('INSERT OR IGNORE INTO unit(name) VALUES (?)',(name,))
        if not db.execute('SELECT 1 FROM category').fetchone(): db.execute("INSERT INTO category(name) VALUES ('测试-虚构温度传感器')")
        cid=db.execute('SELECT id FROM category ORDER BY id LIMIT 1').fetchone()[0]
        uid=db.execute('SELECT id FROM unit ORDER BY id LIMIT 1').fetchone()[0]
        for i in range(1,5):
            db.execute('''INSERT OR IGNORE INTO product(code,name,model,spec,category_id,unit_id,purchase_price_cent,retail_price_cent,ext_attrs) VALUES (?,?,?,?,?,?,?,?,?)''',(f'TEST-P{i:03}',f'测试-虚构温度传感器{i}',f'TEST-TEMP-X{i:03}',f'测试规格{i}（非真实型号）',cid,uid,1000*i,1800*i,'{"测试数据":true,"探头":"虚构探头","线长米":2}'))
        for kind,prefix in [('customer','C'),('supplier','S'),('processor','O')]:
            for i in range(1,4):
                db.execute('INSERT OR IGNORE INTO partner(code,name,partner_type,contact) VALUES (?,?,?,?)',(f'TEST-{prefix}{i:03}',f'测试-虚构{kind}-{i}',kind,f'测试联系人{i}'))
        for i in range(1,3): db.execute('INSERT OR IGNORE INTO warehouse(code,name) VALUES (?,?)',(f'TEST-W{i:03}',f'测试-虚构仓库{i}'))
        for name,kind in [('测试-虚构现金','cash'),('测试-虚构银行账户','bank')]: db.execute('INSERT OR IGNORE INTO account(name,account_type) VALUES (?,?)',(name,kind))
        if not db.execute('SELECT 1 FROM department').fetchone(): db.execute("INSERT INTO department(name) VALUES ('测试-虚构部门')")
        if not db.execute('SELECT 1 FROM employee').fetchone(): db.execute("INSERT INTO employee(name,department_id) SELECT '测试-虚构职员',id FROM department LIMIT 1")
        if not db.execute('SELECT 1 FROM expense_subject').fetchone(): db.execute("INSERT INTO expense_subject(name) VALUES ('测试-虚构费用')")
    print('测试种子完成：不导入任何真实资料；期初为空，待页面录入。重复运行不覆盖密码和业务数据。')
if __name__=='__main__': seed()
