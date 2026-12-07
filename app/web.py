from decimal import Decimal
from fastapi.responses import RedirectResponse
from fastapi.templating import Jinja2Templates
from app.db import ROOT
from app.services.masters import SPECS
from app.services.trade import KINDS

templates=Jinja2Templates(directory=ROOT/'templates')
templates.env.globals['bill_labels']={**{k:v[0] for k,v in KINDS.items()},'opening_balance':'期初余额'}
templates.env.filters['money']=lambda v:f'{Decimal(v or 0)/100:.2f}'
MENU=[('dashboard','首页','/'),('masters','基础资料','/masters/product'),('opening','期初开账','/opening'),('stock','库存查询','/stock'),('finance','往来与账户','/finance'),('system','用户与菜单权限','/system'),('trade','贸易单据','/trade/purchase_order'),('reports','基础报表','/reports')]

def render(request,name,user=None,**extra):
    return templates.TemplateResponse(request=request,name=name,context={'user':user,'menu':MENU,'specs':SPECS,**extra})

def redirect(url): return RedirectResponse(url,303)

