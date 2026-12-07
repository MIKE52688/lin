from decimal import Decimal,ROUND_HALF_UP
from app.services.opening import active_row
D=lambda n:Decimal(str(n))
MAX_AMOUNT=9000000000000000

def rounded(value):
    amount=int(D(value).quantize(Decimal('1'),rounding=ROUND_HALF_UP))
    if abs(amount)>MAX_AMOUNT: raise ValueError('金额超出允许范围')
    return amount

def move(db,product_id,warehouse_id,qty,inbound,bill_type,bill_id,in_cost=None):
    """同一写事务中调用。使用未舍入的总成本/数量分摊，清仓时结清尾差。"""
    p=active_row(db,'product',product_id);active_row(db,'warehouse',warehouse_id)
    if p['cost_method']!='moving_avg' or p['batch_enabled'] or p['serial_enabled']:
        raise ValueError('M1仅支持不启用批次/序列号的移动加权平均商品')
    qty=D(qty)
    if qty<=0: raise ValueError('出入库数量必须大于0')
    row=db.execute("SELECT * FROM stock WHERE product_id=? AND warehouse_id=? AND location_id IS NULL AND batch_no=''",(product_id,warehouse_id)).fetchone()
    old_qty=D(row['qty']) if row else D(0);old_cost=row['total_cost_cent'] if row else 0
    if inbound:
        if in_cost is None or in_cost<0: raise ValueError('入库成本无效')
        cost=in_cost;new_qty=old_qty+qty;new_cost=old_cost+cost
    else:
        if old_qty<qty: raise ValueError(f'库存不足：{p["name"]}，当前{old_qty}，需要{qty}')
        cost=old_cost if qty==old_qty else min(old_cost,rounded(D(old_cost)*qty/old_qty))
        new_qty=old_qty-qty;new_cost=old_cost-cost
    if new_cost>MAX_AMOUNT: raise ValueError('库存成本超出允许范围')
    avg=rounded(D(new_cost)/new_qty) if new_qty else 0
    if row: db.execute('UPDATE stock SET qty=?,total_cost_cent=?,avg_cost_cent=? WHERE id=?',(float(new_qty),new_cost,avg,row['id']))
    else: db.execute('INSERT INTO stock(product_id,warehouse_id,qty,total_cost_cent,avg_cost_cent) VALUES (?,?,?,?,?)',(product_id,warehouse_id,float(new_qty),new_cost,avg))
    db.execute('''INSERT INTO stock_ledger(product_id,warehouse_id,bill_type,bill_id,qty_in,qty_out,cost_cent,balance_qty,balance_cost_cent) VALUES (?,?,?,?,?,?,?,?,?)''',(product_id,warehouse_id,bill_type,bill_id,float(qty) if inbound else 0,float(qty) if not inbound else 0,cost,float(new_qty),new_cost))
    return cost
