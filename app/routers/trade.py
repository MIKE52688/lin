from datetime import date
from fastapi import APIRouter,Request,HTTPException
from app.db import connect,config
from app.security import current_user,csrf
from app.web import render,redirect
from app.services.trade import KINDS,LINKS,PARTNER_KINDS,MONEY,kind_info,bill,create_document,transition,source_progress,target_balance,settlement_side
from app.services.inventory import D
router=APIRouter()

@router.get('/trade/{kind}')
def documents(request:Request,kind:str):
    user=current_user(request,'trade');label,item_table,_=kind_info(kind)
    with connect() as db:
        rows=db.execute(f'''SELECT b.*,p.name partner_name FROM {kind} b LEFT JOIN partner p ON p.id=b.partner_id ORDER BY b.id DESC LIMIT 200''').fetchall()
    return render(request,'documents.html',user,kind=kind,label=label,kinds=KINDS,rows=rows)

@router.get('/trade/{kind}/new')
def new_document(request:Request,kind:str,source:int|None=None):
    user=current_user(request,'trade');label,_,_=kind_info(kind)
    with connect() as db:
        options={t:db.execute(f'SELECT * FROM {t} '+('WHERE is_active=1 ' if t!='expense_subject' else '')+'ORDER BY id').fetchall() for t in ('product','warehouse','partner','account','expense_subject')}
        record={};prefill=[];source_options=[]
        if kind in LINKS:
            sk=LINKS[kind]
            source_options=db.execute(f"SELECT id,bill_no FROM {sk} WHERE status='posted' ORDER BY id DESC").fetchall()
            if source:
                head=bill(db,sk,source)
                if head['status']!='posted': raise ValueError('来源单据尚未过账')
                record=dict(head);record['source_bill_id']=source
                lines=db.execute(f'SELECT * FROM {KINDS[sk][1]} WHERE bill_id=? ORDER BY id',(source,)).fetchall()
                for line in lines:
                    done,_,_=source_progress(db,kind,line['id']);remaining=D(line['qty'])-done
                    if remaining>0: prefill.append({**dict(line),'source_item_id':line['id'],'qty':str(remaining)})
        default_date=max(date.today().isoformat(),config(db,'opening_date'),config(db,'last_post_date'))
        targets=[]
        if kind in ('receipt','payment'):
            for table,side in [('sales_bill','receivable'),('purchase_bill','payable'),('opening_balance',None)]:
                where="status='posted'" if side else "obj_type IN ('receivable','payable')"
                for row in db.execute(f'SELECT * FROM {table} WHERE {where} ORDER BY id'):
                    this_side=side or row['obj_type']
                    balance,_=target_balance(db,table,row['id'],this_side,row['partner_id'])
                    if balance:
                        targets.append({'type':table,'id':row['id'],'partner_id':row['partner_id'],'side':this_side,'balance':balance,'label':row['bill_no'] if side else f'期初#{row["id"]}'})
    return render(request,'document_form.html',user,kind=kind,label=label,kinds=KINDS,record=record,prefill=prefill,source_options=source_options,default_date=default_date,targets=targets,partner_required=kind in PARTNER_KINDS,money=kind in MONEY,**options)

@router.post('/trade/{kind}')
async def save_document(request:Request,kind:str):
    user=current_user(request,'trade');form=await request.form();csrf(request,form,user);kind_info(kind)
    items=[]
    if kind in ('receipt','payment'):
        targets=form.getlist('target');amounts=form.getlist('allocation_amount')
        for i,target in enumerate(targets):
            amount=amounts[i] if i<len(amounts) else ''
            if not target and not amount: continue
            try: typ,key=target.split(':',1)
            except ValueError: raise ValueError('请选择有效核销目标')
            items.append({'target_type':typ,'target_id':key,'amount':amount})
    elif kind!='income_expense':
        columns={k:form.getlist(k) for k in ('product_id','qty','unit_price','source_item_id')}
        for i,pid in enumerate(columns['product_id']):
            line={k:(v[i] if i<len(v) else '') for k,v in columns.items()}
            if not pid and not line['qty']: continue
            items.append(line)
    oid=create_document(kind,dict(form),items,user['id'])
    return redirect(f'/trade/{kind}/{oid}')

@router.get('/trade/{kind}/{oid}')
def document_detail(request:Request,kind:str,oid:int):
    user=current_user(request,'trade');label,item_table,_=kind_info(kind)
    with connect() as db:
        head=bill(db,kind,oid)
        if item_table and kind not in MONEY:
            lines=db.execute(f'SELECT i.*,p.code,p.name FROM {item_table} i JOIN product p ON p.id=i.product_id WHERE bill_id=? ORDER BY i.id',(oid,)).fetchall()
        else: lines=db.execute(f'SELECT * FROM {item_table} WHERE bill_id=?',(oid,)).fetchall() if item_table else []
        names={}
        for field,table in [('partner_id','partner'),('warehouse_id','warehouse'),('account_id','account'),('to_warehouse_id','warehouse')]:
            if field in head.keys() and head[field]:
                row=db.execute(f'SELECT name FROM {table} WHERE id=?',(head[field],)).fetchone();names[field]=row['name'] if row else ''
    conversions={'purchase_order':'purchase_bill','sales_order':'sales_bill','purchase_bill':'purchase_return','sales_bill':'sales_return'}
    return render(request,'document_detail.html',user,kind=kind,label=label,head=head,lines=lines,names=names,money=kind in MONEY,convert=conversions.get(kind))

@router.post('/trade/{kind}/{oid}/{action}')
async def document_action(request:Request,kind:str,oid:int,action:str):
    user=current_user(request,'trade');form=await request.form();csrf(request,form,user)
    transition(kind,oid,action,user['id']);return redirect(f'/trade/{kind}/{oid}')
