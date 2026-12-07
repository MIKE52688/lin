"""M1 增量迁移：保持原74张表，增加行成本、来源行、退款标记与查询视图。"""
from app.db import connect,config,ROOT
ITEMS={'purchase_item':'purchase_order_item','sales_item':'sales_order_item','purchase_return_item':'purchase_item','sales_return_item':'sales_item','transfer_item':None,'adjust_item':None,'other_item':None}

def migrate():
    with connect(True) as db:
        if config(db,'schema_version')=='1': return
        for table,target in ITEMS.items():
            cols={r['name'] for r in db.execute(f'PRAGMA table_info({table})')}
            if 'cost_cent' not in cols: db.execute(f'ALTER TABLE {table} ADD COLUMN cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(cost_cent>=0)')
            if target and 'source_item_id' not in cols: db.execute(f'ALTER TABLE {table} ADD COLUMN source_item_id INTEGER REFERENCES {target}(id)')
        for table in ['receipt','payment']:
            cols={r['name'] for r in db.execute(f'PRAGMA table_info({table})')}
            if 'settlement_kind' not in cols:
                db.execute(f"ALTER TABLE {table} ADD COLUMN settlement_kind TEXT NOT NULL DEFAULT 'normal' CHECK(settlement_kind IN ('normal','refund'))")
        # 文件中每条均为独立DDL；不使用会隐式提交的executescript。
        for statement in (ROOT/'sql/m1-views.sql').read_text().split(';'):
            if statement.strip(): db.execute(statement)
        for code,label in [('trade','贸易单据'),('reports','基础报表')]:
            db.execute('INSERT OR IGNORE INTO permission(code,name) VALUES (?,?)',(code,label))
            db.execute("INSERT OR IGNORE INTO role_permission SELECT r.id,p.id FROM role r CROSS JOIN permission p WHERE r.code='admin' AND p.code=?",(code,))
        db.execute("INSERT INTO sys_config(key,value) VALUES ('schema_version','1') ON CONFLICT(key) DO UPDATE SET value='1'")
