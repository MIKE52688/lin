import json
from app.db import config,audit
from app.services.opening import cents,number
# 表名和字段均来自此白名单，绝不从输入拼接任意 SQL。
SPECS={
 'product':('商品/型号',{'code':'编号','name':'名称','model':'型号','spec':'规格','category_id':'分类','unit_id':'单位','material_type':'物料类型','purchase_price_cent':'进货价（元）','retail_price_cent':'零售价（元）','safety_stock':'安全库存','ext_attrs':'扩展属性JSON'}),
 'partner':('客户/供应商',{'code':'编号','name':'名称','partner_type':'类型','contact':'联系人','phone':'电话','address':'地址','tax_no':'税号','bank_info':'开户信息','credit_limit_cent':'信用额度（元）','credit_days':'账期天数'}),
 'warehouse':('仓库',{'code':'编号','name':'名称','wh_type':'仓库类型'}),
 'category':('商品分类',{'name':'名称','parent_id':'父分类'}),
 'unit':('单位',{'name':'名称'}),
 'department':('部门',{'name':'名称','parent_id':'父部门'}),
 'employee':('职员',{'name':'姓名','department_id':'部门','phone':'电话'}),
 'account':('现金银行账户',{'name':'名称','account_type':'账户类型'}),
 'expense_subject':('费用科目',{'name':'名称','parent_id':'父科目'}),
 'location':('货位（预留）',{'warehouse_id':'仓库','code':'编号','name':'名称'})}
ENUMS={'material_type':['goods','raw','semi','finished'],'partner_type':['customer','supplier','both','processor'],'wh_type':['normal','workshop','outsourced'],'account_type':['cash','bank']}

def lookup_table(table,key):
    return table if key=='parent_id' else {'category_id':'category','unit_id':'unit','department_id':'department','warehouse_id':'warehouse'}.get(key)

def save(db,table,form,user_id,oid=None):
    fields=SPECS[table][1];values={}
    for key in fields:
        raw=str(form.get(key,'')).strip()
        if key in ('code','name') and not raw: raise ValueError('编号和名称不能为空')
        if len(raw)>2000: raise ValueError('字段过长，最多2000字符')
        if key in ENUMS and raw not in ENUMS[key]: raise ValueError('类型选项无效')
        if key.endswith('_cent'): value=cents(raw or '0')
        elif key in ('credit_days',):
            try: value=int(raw or 0)
            except ValueError: raise ValueError('账期必须是整数')
            if not 0<=value<=3650: raise ValueError('账期须在0至3650天之间')
        elif key=='safety_stock': value=float(number(raw or '0','安全库存',4))
        elif key.endswith('_id'):
            try: value=int(raw) if raw else None
            except ValueError: raise ValueError('关联资料无效')
            if value is not None:
                target=lookup_table(table,key)
                if not db.execute(f'SELECT 1 FROM "{target}" WHERE id=?',(value,)).fetchone(): raise ValueError('关联资料不存在')
                if key=='parent_id':
                    current=value;seen=set()
                    while current:
                        if current==oid or current in seen: raise ValueError('父级不能形成循环')
                        seen.add(current)
                        row=db.execute(f'SELECT parent_id FROM "{table}" WHERE id=?',(current,)).fetchone()
                        current=row[0] if row else None
        elif key=='ext_attrs':
            try:
                parsed=json.loads(raw or '{}')
                if not isinstance(parsed,dict): raise ValueError()
                value=json.dumps(parsed,ensure_ascii=False)
            except ValueError: raise ValueError('扩展属性必须是JSON对象')
        else: value=raw
        values[key]=value
    if table=='location' and values['warehouse_id'] is None: raise ValueError('货位必须选择仓库')
    if oid:
        if not db.execute(f'SELECT 1 FROM "{table}" WHERE id=?',(oid,)).fetchone(): raise ValueError('资料不存在')
        # 开账后不改变期初往来和账户归类。
        if config(db,'opened')=='1' and table in ('partner','account'):
            key='partner_type' if table=='partner' else 'account_type'
            old=db.execute(f'SELECT "{key}" FROM "{table}" WHERE id=?',(oid,)).fetchone()[0]
            if old!=values[key]: raise ValueError('开账后不允许改变往来/账户类型')
        sql=','.join(f'"{k}"=?' for k in values)
        db.execute(f'UPDATE "{table}" SET {sql} WHERE id=?',(*values.values(),oid))
    else:
        keys=','.join(f'"{k}"' for k in values);marks=','.join('?' for _ in values)
        oid=db.execute(f'INSERT INTO "{table}" ({keys}) VALUES ({marks})',tuple(values.values())).lastrowid
    audit(db,user_id,'save_master',table,oid)
