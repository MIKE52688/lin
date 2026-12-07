import sqlite3
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles
from app.db import ROOT,initialize
from app.web import templates,MENU
from app.routers import auth,masters,opening,queries,system,trade,reports

@asynccontextmanager
async def lifespan(app):
    initialize()
    yield
app=FastAPI(title='虚构测试 ERP · M1',lifespan=lifespan,docs_url=None,redoc_url=None)
app.mount('/static',StaticFiles(directory=ROOT/'static'),name='static')

@app.middleware('http')
async def headers(request,call_next):
    response=await call_next(request)
    response.headers['X-Content-Type-Options']='nosniff'
    response.headers['X-Frame-Options']='DENY'
    response.headers['Content-Security-Policy']="default-src 'self'; style-src 'self'; form-action 'self'; frame-ancestors 'none'"
    response.headers['Cache-Control']='no-store'
    return response

@app.exception_handler(ValueError)
async def invalid(request,exc):
    return HTMLResponse(templates.get_template('error.html').render(message=str(exc),user=None,menu=MENU),status_code=400)

@app.exception_handler(sqlite3.IntegrityError)
async def integrity(request,exc):
    return HTMLResponse(templates.get_template('error.html').render(message='保存失败：编号重复、关联资料无效，或数据已被开账锁定。',user=None,menu=MENU),status_code=400)


for module in (auth,masters,opening,queries,system,trade,reports):
    app.include_router(module.router)
