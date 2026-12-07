from datetime import date
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP
from app.db import connect,config,audit

def number(value,label,places=2):
    try:
        n=Decimal(str(value))
        if not n.is_finite() or n<0 or n>Decimal('1000000000') or n.as_tuple().exponent < -places:
            raise ValueError()
        return n
    except (InvalidOperation,ValueError):
        raise ValueError(f'{label}须为0至10亿的数值，最多{places}位小数')

def cents(value,label='金额'):
    return int(number(value,label)*100)

def unlocked(db):
    if config(db,'opened')=='1':
        raise ValueError('已开账，期初数据与成本算法已锁定')

def active_row(db,table,key):
    try: key=int(key)
    except (TypeError,ValueError): raise ValueError('请选择有效的基础资料')
    row=db.execute(f'SELECT * FROM "{table}" WHERE id=? AND is_active=1',(key,)).fetchone()
    if row is None: raise ValueError('所选基础资料不存在或已停用')
    return row

def save_opening(form,user_id):
    kind=form.get('obj_type')
    if kind not in ('stock','receivable','payable','cash'): raise ValueError('无效期初类型')
    try: opening_date=date.fromisoformat(str(form.get('opening_date'))).isoformat()
    except ValueError: raise ValueError('期初日期无效')
    product=warehouse=partner=account=None
    qty=Decimal(0);unit_cost=0
    with connect(True) as db:
        unlocked(db)
        if db.execute('SELECT 1 FROM opening_balance LIMIT 1').fetchone() and opening_date!=config(db,'opening_date'):
            raise ValueError('所有期初明细须使用同一期初日期；清空期初草稿后才能改日期')
        if kind=='stock':
            product=active_row(db,'product',form.get('product_id'))['id']
            warehouse=active_row(db,'warehouse',form.get('warehouse_id'))['id']
            qty=number(form.get('qty'),'数量',4)
            if qty<=0: raise ValueError('库存数量须大于0')
            unit_cost=cents(form.get('unit_cost'),'单位成本')
            amount=int((qty*unit_cost).quantize(Decimal('1'),rounding=ROUND_HALF_UP))
            if amount>9000000000000000: raise ValueError('库存总成本超出允许范围')
            where='obj_type=? AND product_id=? AND warehouse_id=?';args=(kind,product,warehouse)
        elif kind in ('receivable','payable'):
            row=active_row(db,'partner',form.get('partner_id'))
            allowed=('customer','both') if kind=='receivable' else ('supplier','both','processor')
            if row['partner_type'] not in allowed: raise ValueError('往来单位类型不匹配')
            partner=row['id'];amount=cents(form.get('amount'))
            where='obj_type=? AND partner_id=?';args=(kind,partner)
        else:
            account=active_row(db,'account',form.get('account_id'))['id'];amount=cents(form.get('amount'))
            where='obj_type=? AND account_id=?';args=(kind,account)
        existing=db.execute(f'SELECT id FROM opening_balance WHERE {where}',args).fetchone()
        values=(kind,product,warehouse,partner,account,float(qty),unit_cost,amount,opening_date,user_id)
        if existing:
            db.execute('''UPDATE opening_balance SET obj_type=?,product_id=?,warehouse_id=?,partner_id=?,account_id=?,qty=?,unit_cost_cent=?,amount_cent=?,opening_date=?,created_by=? WHERE id=?''',values+(existing['id'],))
            oid=existing['id']
        else:
            oid=db.execute('''INSERT INTO opening_balance(obj_type,product_id,warehouse_id,partner_id,account_id,qty,unit_cost_cent,amount_cent,opening_date,created_by) VALUES (?,?,?,?,?,?,?,?,?,?)''',values).lastrowid
        db.execute("UPDATE sys_config SET value=? WHERE key='opening_date'",(opening_date,))
        audit(db,user_id,'save_opening','opening_balance',oid,f'{kind};amount_cent={amount}')

def delete_opening(key,user_id):
    with connect(True) as db:
        unlocked(db)
        db.execute('DELETE FROM opening_balance WHERE id=?',(key,))
        audit(db,user_id,'delete_opening','opening_balance',key)

def post_opening(user_id):
    with connect(True) as db:
        unlocked(db)
        rows=db.execute('SELECT * FROM opening_balance ORDER BY id').fetchall()
        if not rows: raise ValueError('请先录入期初数据，再开账')
        if db.execute('SELECT 1 FROM stock LIMIT 1').fetchone() or db.execute('SELECT 1 FROM stock_ledger LIMIT 1').fetchone():
            raise ValueError('已有库存或流水，禁止覆盖开账')
        for row in rows:
            if row['obj_type']=='stock':
                product=active_row(db,'product',row['product_id'])
                active_row(db,'warehouse',row['warehouse_id'])
                if product['cost_method']!='moving_avg': raise ValueError('M0仅实现移动加权平均开账')
                avg=int((Decimal(row['amount_cent'])/Decimal(str(row['qty']))).quantize(Decimal('1'),rounding=ROUND_HALF_UP))
                db.execute('INSERT INTO stock(product_id,warehouse_id,qty,avg_cost_cent,total_cost_cent) VALUES (?,?,?,?,?)',(row['product_id'],row['warehouse_id'],row['qty'],avg,row['amount_cent']))
                db.execute('''INSERT INTO stock_ledger(product_id,warehouse_id,bill_type,bill_id,qty_in,cost_cent,balance_qty,balance_cost_cent) VALUES (?,?,'opening_balance',?,?,?,?,?)''',(row['product_id'],row['warehouse_id'],row['id'],row['qty'],row['amount_cent'],row['qty'],row['amount_cent']))
            elif row['obj_type']=='cash':
                active_row(db,'account',row['account_id'])
                db.execute('UPDATE account SET opening_balance_cent=? WHERE id=?',(row['amount_cent'],row['account_id']))
            else:
                partner=active_row(db,'partner',row['partner_id'])
                allowed=('customer','both') if row['obj_type']=='receivable' else ('supplier','both','processor')
                if partner['partner_type'] not in allowed: raise ValueError('期初往来类型不匹配')
        db.execute("UPDATE sys_config SET value='1' WHERE key='opened'")
        audit(db,user_id,'post_opening','opening_balance',None,f'{len(rows)} rows; date={config(db,"opening_date")}')
