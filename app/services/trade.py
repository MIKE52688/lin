"""M1 单据事务。所有表名来自固定白名单，金额为整数分。"""
from datetime import date
from app.db import connect,config,audit
from app.services.opening import number,cents,active_row
from app.services.inventory import D,rounded,move

KINDS={
 'purchase_order':('采购订单','purchase_order_item','CGDD'),
 'purchase_bill':('进货单','purchase_item','JH'),
 'purchase_return':('进货退货','purchase_return_item','JHTH'),
 'sales_order':('销售订单','sales_order_item','XSDD'),
 'sales_bill':('销售单','sales_item','XS'),
 'sales_return':('销售退货','sales_return_item','XSTH'),
 'transfer_bill':('调拨单','transfer_item','DB'),
 'stock_adjust':('报损/报溢单','adjust_item','SY'),
 'stock_other':('其他出入库单','other_item','QT'),
 'receipt':('收款单','receipt_item','SK'),
 'payment':('付款单','payment_item','FK'),
 'income_expense':('收入/费用单',None,'FY')}
LINKS={'purchase_bill':'purchase_order','sales_bill':'sales_order','purchase_return':'purchase_bill','sales_return':'sales_bill'}
MONEY=('receipt','payment','income_expense')
PARTNER_KINDS=('purchase_order','purchase_bill','purchase_return','sales_order','sales_bill','sales_return','receipt','payment')

def kind_info(kind):
    if kind not in KINDS: raise ValueError('单据类型不存在')
    return KINDS[kind]

def integer(raw,label='编号',optional=False):
    if optional and raw in (None,''): return None
    try:
        n=int(str(raw))
        if n<=0: raise ValueError()
        return n
    except (TypeError,ValueError): raise ValueError(f'{label}无效')

def bill(db,kind,bid):
    kind_info(kind)
    row=db.execute(f'SELECT * FROM {kind} WHERE id=?',(integer(bid),)).fetchone()
    if not row: raise ValueError('单据不存在')
    return row

def ready(db,bill_date):
    if config(db,'opened')!='1': raise ValueError('请先完成期初开账')
    try: value=date.fromisoformat(str(bill_date)).isoformat()
    except ValueError: raise ValueError('单据日期无效')
    if value<config(db,'opening_date'): raise ValueError('单据日期不能早于期初日期')
    return value

def next_no(db,kind,bill_date):
    prefix=KINDS[kind][2];day=bill_date.replace('-','')
    db.execute('INSERT INTO bill_no_seq(prefix,date,seq) VALUES (?,?,1) ON CONFLICT(prefix,date) DO UPDATE SET seq=seq+1',(prefix,day))
    seq=db.execute('SELECT seq FROM bill_no_seq WHERE prefix=? AND date=?',(prefix,day)).fetchone()[0]
    return f'{prefix}{day}{seq:05}'

def insert(db,table,values):
    keys=','.join(values);marks=','.join('?' for _ in values)
    return db.execute(f'INSERT INTO {table} ({keys}) VALUES ({marks})',tuple(values.values())).lastrowid

def check_partner(db,kind,partner_id,settlement_kind='normal'):
    row=active_row(db,'partner',partner_id)
    purchase=kind.startswith('purchase') or (kind=='payment' and settlement_kind=='normal') or (kind=='receipt' and settlement_kind=='refund')
    allowed=('supplier','both','processor') if purchase else ('customer','both')
    if row['partner_type'] not in allowed: raise ValueError('客户/供应商类型与单据不匹配')
    return row['id']

def source_progress(db,kind,source_item_id):
    item_table=KINDS[kind][1]
    rows=db.execute(f'''SELECT i.qty,i.amount_cent,i.cost_cent FROM {item_table} i JOIN {kind} b ON b.id=i.bill_id WHERE i.source_item_id=? AND b.status='posted' ''',(source_item_id,)).fetchall()
    return sum((D(r['qty']) for r in rows),D(0)),sum(r['amount_cent'] for r in rows),sum(r['cost_cent'] for r in rows)

def linked_values(db,kind,head,line):
    source_kind=LINKS[kind];source_head=bill(db,source_kind,head['source_bill_id'])
    if source_head['status']!='posted': raise ValueError('来源单据须已确认/过账')
    if source_head['partner_id']!=head['partner_id']: raise ValueError('来源单据往来单位不匹配')
    if head['bill_date']<source_head['bill_date']: raise ValueError('日期不能早于来源单据')
    source=db.execute(f'SELECT * FROM {KINDS[source_kind][1]} WHERE id=? AND bill_id=?',(line['source_item_id'],source_head['id'])).fetchone()
    if not source or source['product_id']!=line['product_id']: raise ValueError('来源明细与商品不匹配')
    if kind.endswith('return') and head['warehouse_id']!=source_head['warehouse_id']: raise ValueError('M1退货须回到原仓库')
    done_qty,done_amount,done_cost=source_progress(db,kind,source['id'])
    qty=D(line['qty']);total=D(source['qty'])
    if done_qty+qty>total: raise ValueError('超出来源单据剩余可执行/可退数量')
    amount=rounded(D(source['amount_cent'])*(done_qty+qty)/total)-done_amount
    restored_cost=0
    if kind=='sales_return': restored_cost=rounded(D(source['cost_cent'])*(done_qty+qty)/total)-done_cost
    return source,amount,restored_cost

def create_document(kind,data,items,user_id):
    kind_info(kind)
    if not isinstance(items,list) or len(items)>100: raise ValueError('每张单据最多100行')
    with connect(True) as db:
        bill_date=ready(db,data.get('bill_date'))
        head={'bill_no':next_no(db,kind,bill_date),'bill_date':bill_date,'created_by':user_id,'remark':str(data.get('remark',''))[:2000]}
        sk=data.get('settlement_kind','normal')
        if sk not in ('normal','refund'): raise ValueError('核销方向无效')
        if kind in PARTNER_KINDS: head['partner_id']=check_partner(db,kind,data.get('partner_id'),sk)
        if kind not in MONEY:
            head['warehouse_id']=active_row(db,'warehouse',data.get('warehouse_id'))['id']
        if kind=='transfer_bill':
            head['from_warehouse_id']=head['warehouse_id']
            head['to_warehouse_id']=active_row(db,'warehouse',data.get('to_warehouse_id'))['id']
            if head['from_warehouse_id']==head['to_warehouse_id']: raise ValueError('调出仓和调入仓不能相同')
        if kind in ('stock_adjust','stock_other','income_expense'):
            direction=data.get('direction')
            if direction not in (('income','expense') if kind=='income_expense' else ('in','out')): raise ValueError('业务方向无效')
            head['direction']=direction
        if kind in ('receipt','payment'): head['settlement_kind']=sk
        if kind in MONEY: head['account_id']=active_row(db,'account',data.get('account_id'))['id']
        if kind=='income_expense':
            sid=integer(data.get('subject_id'),'费用科目')
            if not db.execute('SELECT 1 FROM expense_subject WHERE id=?',(sid,)).fetchone(): raise ValueError('费用科目不存在')
            head['subject_id']=sid;head['total_amount_cent']=cents(data.get('amount'))
            if head['total_amount_cent']<=0: raise ValueError('金额须大于0')
        source_id=integer(data.get('source_bill_id'),optional=True)
        if kind.endswith('return') and not source_id: raise ValueError('退货必须关联原进货/销售单')
        if source_id:
            if kind not in LINKS: raise ValueError('该单据不接受来源单据')
            head['source_bill_id']=source_id;head['source_bill_type']=LINKS[kind]
            if kind=='purchase_return': head['source_purchase_id']=source_id
            if kind=='sales_return': head['source_sales_id']=source_id
        lines=[];seen=set()
        for item in items:
            if kind in ('receipt','payment'):
                target=item.get('target_type')
                target_id=integer(item.get('target_id'),'核销目标')
                side=settlement_side(kind,sk)
                expected='sales_bill' if side=='receivable' else 'purchase_bill'
                if target not in ('opening_balance',expected): raise ValueError('核销目标类型错误')
                pair=(target,target_id)
                if pair in seen: raise ValueError('同一核销目标不能重复填写')
                seen.add(pair)
                amount=cents(item.get('amount'))
                if amount<=0: raise ValueError('核销金额须大于0')
                validate_target(db,head,kind,target,target_id,amount)
                lines.append({target+'_id':target_id,'amount_cent':amount})
            elif kind!='income_expense':
                pid=active_row(db,'product',item.get('product_id'))['id']
                qty=number(item.get('qty'),'数量',4)
                if qty<=0: raise ValueError('数量须大于0')
                price=cents(item.get('unit_price','0'),'单价')
                line={'product_id':pid,'qty':float(qty),'unit_price_cent':price,'amount_cent':rounded(qty*price)}
                if source_id:
                    sid=integer(item.get('source_item_id'),'来源行')
                    if sid in seen: raise ValueError('同一来源行不能重复填写')
                    seen.add(sid);line['source_item_id']=sid
                    source,amount,_=linked_values(db,kind,head,line)
                    line['unit_price_cent']=source['unit_price_cent'];line['amount_cent']=amount
                elif item.get('source_item_id'): raise ValueError('选择来源行时必须选择来源单据')
                lines.append(line)
        if kind!='income_expense':
            if not lines: raise ValueError('至少填写一条有效明细')
            head['total_amount_cent']=rounded(sum(x['amount_cent'] for x in lines))
        oid=insert(db,kind,head)
        for line in lines: insert(db,KINDS[kind][1],{'bill_id':oid,**line})
        audit(db,user_id,'create_draft',kind,oid)
        return oid

def settlement_side(kind,sk):
    return 'receivable' if (kind=='receipt')==(sk=='normal') else 'payable'

def target_balance(db,target,target_id,side,partner_id):
    if target=='opening_balance':
        row=db.execute('SELECT * FROM opening_balance WHERE id=? AND obj_type=? AND partner_id=?',(target_id,side,partner_id)).fetchone()
        if not row: raise ValueError('期初核销对象、往来单位或应收应付方向不匹配')
        amount=row['amount_cent'];target_date=row['opening_date']
    else:
        expected='sales_bill' if side=='receivable' else 'purchase_bill'
        if target!=expected: raise ValueError('核销目标类型错误')
        row=bill(db,target,target_id)
        if row['status']!='posted' or row['partner_id']!=partner_id: raise ValueError('核销单据尚未过账或往来单位不匹配')
        rt='sales_return' if side=='receivable' else 'purchase_return'
        returned=db.execute(f"SELECT COALESCE(SUM(total_amount_cent),0) FROM {rt} WHERE source_bill_id=? AND status='posted'",(target_id,)).fetchone()[0]
        amount=row['total_amount_cent']-returned;target_date=row['bill_date']
    # 核销明细作为唯一扣减来源，主表已收/已付字段仅为同步显示。
    for money in ('receipt','payment'):
        rows=db.execute(f'''SELECT b.settlement_kind,i.amount_cent FROM {money}_item i JOIN {money} b ON b.id=i.bill_id WHERE i.{target}_id=? AND b.status='posted' ''',(target_id,)).fetchall()
        for alloc in rows:
            if settlement_side(money,alloc['settlement_kind'])==side:
                amount+=(-1 if alloc['settlement_kind']=='normal' else 1)*alloc['amount_cent']
    return amount,target_date

def validate_target(db,head,kind,target,target_id,amount):
    side=settlement_side(kind,head.get('settlement_kind','normal'))
    balance,target_date=target_balance(db,target,target_id,side,head['partner_id'])
    if head['bill_date']<target_date: raise ValueError('核销日期不能早于来源单据')
    if head.get('settlement_kind','normal')=='normal':
        if amount>balance: raise ValueError(f'核销金额超过剩余未结金额：{balance/100:.2f}元')
    elif amount>-balance: raise ValueError(f'退款金额超过退货后的可退余额：{-balance/100:.2f}元')

def transition(kind,oid,action,user_id):
    kind_info(kind)
    with connect(True) as db:
        head=bill(db,kind,oid)
        if action=='audit':
            if head['status']!='draft': raise ValueError('只有草稿可以审核')
            db.execute(f"UPDATE {kind} SET status='audited',audited_by=?,audited_at=CURRENT_TIMESTAMP WHERE id=?",(user_id,oid))
        elif action=='cancel':
            if head['status'] not in ('draft','audited'): raise ValueError('已过账单据不可作废或删除，请使用退货/反向业务单')
            db.execute(f"UPDATE {kind} SET status='cancelled' WHERE id=?",(oid,))
        elif action=='post':
            if head['status']!='audited': raise ValueError('须先审核，且单据不可重复过账')
            ready(db,head['bill_date'])
            if config(db,'last_post_date') and head['bill_date']<config(db,'last_post_date'):
                raise ValueError('为保证移动平均和对账顺序，过账日期不能早于最近已过账业务日期')
            post_in_transaction(db,kind,head)
            db.execute(f"UPDATE {kind} SET status='posted',posted_at=CURRENT_TIMESTAMP WHERE id=?",(oid,))
            db.execute("INSERT INTO sys_config VALUES ('last_post_date',?) ON CONFLICT(key) DO UPDATE SET value=excluded.value",(head['bill_date'],))
        else: raise ValueError('不支持的单据操作')
        audit(db,user_id,action,kind,oid)

def post_in_transaction(db,kind,head):
    oid=head['id'];item_table=KINDS[kind][1]
    lines=db.execute(f'SELECT * FROM {item_table} WHERE bill_id=? ORDER BY id',(oid,)).fetchall() if item_table else []
    if kind in PARTNER_KINDS: check_partner(db,kind,head['partner_id'],head['settlement_kind'] if kind in ('receipt','payment') else 'normal')
    if kind in MONEY:
        active_row(db,'account',head['account_id'])
        outgoing=kind=='payment' or (kind=='income_expense' and head['direction']=='expense')
        available=db.execute('SELECT balance_cent FROM account_balance WHERE account_id=?',(head['account_id'],)).fetchone()[0]
        if outgoing and available<head['total_amount_cent']: raise ValueError(f'账户余额不足：当前{available/100:.2f}元')
        if not outgoing and available+head['total_amount_cent']>9000000000000000: raise ValueError('账户金额超出允许范围')
        if kind in ('receipt','payment'):
            for line in lines:
                keys=[key for key in ('opening_balance','sales_bill','purchase_bill') if line[key+'_id'] is not None]
                if len(keys)!=1: raise ValueError('核销明细不完整')
                target=keys[0];tid=line[target+'_id']
                validate_target(db,dict(head),kind,target,tid,line['amount_cent'])
                if target!='opening_balance':
                    field='received_cent' if target=='sales_bill' else 'paid_cent'
                    signed=line['amount_cent']*(1 if head['settlement_kind']=='normal' else -1)
                    db.execute(f'UPDATE {target} SET {field}={field}+? WHERE id=?',(signed,tid))
            db.execute(f'UPDATE {kind} SET allocated_cent=total_amount_cent WHERE id=?',(oid,))
        return
    total=0
    for line in lines:
        active_row(db,'product',line['product_id']);active_row(db,'warehouse',head['warehouse_id'])
        cost=0;amount=line['amount_cent'];source=None
        if kind in LINKS and head['source_bill_id']:
            source,amount,cost=linked_values(db,kind,head,line)
            db.execute(f'UPDATE {item_table} SET amount_cent=? WHERE id=?',(amount,line['id']))
        qty=D(line['qty'])
        if kind=='purchase_bill': cost=move(db,line['product_id'],head['warehouse_id'],qty,True,kind,oid,amount)
        elif kind in ('sales_bill','purchase_return'): cost=move(db,line['product_id'],head['warehouse_id'],qty,False,kind,oid)
        elif kind=='sales_return': move(db,line['product_id'],head['warehouse_id'],qty,True,kind,oid,cost)
        elif kind=='transfer_bill':
            cost=move(db,line['product_id'],head['from_warehouse_id'],qty,False,kind,oid)
            move(db,line['product_id'],head['to_warehouse_id'],qty,True,kind,oid,cost)
            amount=cost
        elif kind in ('stock_adjust','stock_other'):
            inbound=head['direction']=='in'
            cost=move(db,line['product_id'],head['warehouse_id'],qty,inbound,kind,oid,amount if inbound else None)
            amount=cost
        if kind not in ('sales_order','purchase_order'):
            db.execute(f'UPDATE {item_table} SET cost_cent=?,amount_cent=? WHERE id=?',(cost,amount,line['id']))
        if source and kind in ('purchase_bill','sales_bill'):
            source_table=KINDS[LINKS[kind]][1];field='received_qty' if kind=='purchase_bill' else 'shipped_qty'
            db.execute(f'UPDATE {source_table} SET {field}=? WHERE id=?',(float(D(source[field])+qty),source['id']))
        total+=amount
    rounded(total)
    db.execute(f'UPDATE {kind} SET total_amount_cent=? WHERE id=?',(total,oid))
    if kind=='purchase_bill': db.execute('UPDATE purchase_bill SET payable_cent=? WHERE id=?',(total,oid))
    if kind=='sales_bill': db.execute('UPDATE sales_bill SET receivable_cent=? WHERE id=?',(total,oid))
    if kind=='sales_bill' and head['source_bill_id']:
        rows=db.execute('SELECT qty,shipped_qty FROM sales_order_item WHERE bill_id=?',(head['source_bill_id'],)).fetchall()
        state='complete' if all(D(r['shipped_qty'])>=D(r['qty']) for r in rows) else 'partial'
        db.execute('UPDATE sales_order SET order_status=? WHERE id=?',(state,head['source_bill_id']))
