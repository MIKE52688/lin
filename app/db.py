import os
import sqlite3
from contextlib import contextmanager
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent

def db_path():
    return Path(os.environ.get('ERP_DB', str(ROOT/'data/erp.sqlite3')))

@contextmanager
def connect(write=False):
    path = db_path()
    path.parent.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(path, timeout=10)
    db.row_factory = sqlite3.Row
    db.execute('PRAGMA foreign_keys=ON')
    db.execute('PRAGMA busy_timeout=10000')
    try:
        if write:
            db.execute('BEGIN IMMEDIATE')
        yield db
        if write:
            db.commit()
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()

def initialize():
    with connect() as db:
        db.executescript((ROOT/'sql/schema.sql').read_text())
        db.execute("INSERT OR IGNORE INTO sys_config VALUES ('opened','0')")
        db.execute("INSERT OR IGNORE INTO sys_config VALUES ('cost_method','moving_avg')")
        db.execute("INSERT OR IGNORE INTO sys_config VALUES ('opening_date','2026-12-01')")
        db.commit()
    from app.migrations import migrate
    migrate()

def config(db, key):
    row=db.execute('SELECT value FROM sys_config WHERE key=?',(key,)).fetchone()
    return row['value'] if row else ''

def audit(db,user_id,action,kind='',obj_id=None,detail=''):
    db.execute('INSERT INTO audit_log(user_id,action,bill_type,bill_id,detail) VALUES (?,?,?,?,?)',(user_id,action,kind,obj_id,detail))
