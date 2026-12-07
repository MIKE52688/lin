# M0 基线数据字典（M1已增量扩展）

当前版本请同时阅读 `M1-data-changes.md`；以下为原基线字段，M1余额视图已替换为统一往来流水口径，原M0视图边界不再代表当前能力。

全量 74 张物理表，另有应收/应付两个视图。按方案把每类主表/明细分开计数；不是30张物理表。所有名称与数据均为测试用途。

金额以整数分保存，页面用元；数量使用 REAL，业务输入先用 Decimal 验证、最多4位小数，总成本按分四舍五入。时间为 ISO/SQLite UTC 文本，会话到期为 Unix 秒。全部外键由每次连接启用。

应收/应付视图是 M0 期初查询口径；M1 必须以事务同步单据已收付字段与核销明细，补齐预收预付及冲红规则后才可用于业务对账。无实际业务过账接口。

## department：部门

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|name|`TEXT NOT NULL`|显示名称|
|parent_id|`INTEGER REFERENCES department(id)`|父节点外键|


## employee：职员

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|name|`TEXT NOT NULL`|显示名称|
|department_id|`INTEGER REFERENCES department(id)`|部门外键|
|phone|`TEXT NOT NULL DEFAULT ''`|电话|
|is_active|`INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))`|1启用/0停用（软删除）|


## category：商品分类

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|name|`TEXT NOT NULL`|显示名称|
|parent_id|`INTEGER REFERENCES category(id)`|父节点外键|


## unit：单位

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|name|`TEXT NOT NULL UNIQUE`|显示名称|


## partner：往来单位（客户/供应商/加工商）

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|code|`TEXT NOT NULL UNIQUE`|唯一编码|
|name|`TEXT NOT NULL`|显示名称|
|partner_type|`TEXT NOT NULL CHECK(partner_type IN ('customer','supplier','both','processor'))`|customer客户/supplier供应商/both两者/processor加工商|
|contact|`TEXT NOT NULL DEFAULT ''`|联系人|
|phone|`TEXT NOT NULL DEFAULT ''`|电话|
|address|`TEXT NOT NULL DEFAULT ''`|地址|
|tax_no|`TEXT NOT NULL DEFAULT ''`|税号|
|bank_info|`TEXT NOT NULL DEFAULT ''`|开户信息|
|credit_limit_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(credit_limit_cent>=0)`|信用额度分|
|credit_days|`INTEGER NOT NULL DEFAULT 0 CHECK(credit_days>=0)`|账期天数|
|is_active|`INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))`|1启用/0停用（软删除）|


## warehouse：仓库

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|code|`TEXT NOT NULL UNIQUE`|唯一编码|
|name|`TEXT NOT NULL`|显示名称|
|wh_type|`TEXT NOT NULL DEFAULT 'normal' CHECK(wh_type IN ('normal','workshop','outsourced'))`|仓库类型|
|is_active|`INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))`|1启用/0停用（软删除）|


## location：货位

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|warehouse_id|`INTEGER NOT NULL REFERENCES warehouse(id)`|仓库外键|
|code|`TEXT NOT NULL`|唯一编码|
|name|`TEXT NOT NULL`|显示名称|
|表约束|`UNIQUE(warehouse_id,code)`|完整约束见建表脚本|


## account：现金银行账户

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|name|`TEXT NOT NULL UNIQUE`|显示名称|
|account_type|`TEXT NOT NULL CHECK(account_type IN ('cash','bank'))`|现金或银行|
|opening_balance_cent|`INTEGER NOT NULL DEFAULT 0`|已开账期初余额分|
|is_active|`INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))`|1启用/0停用（软删除）|


## expense_subject：费用科目

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|name|`TEXT NOT NULL`|显示名称|
|parent_id|`INTEGER REFERENCES expense_subject(id)`|父节点外键|


## product：商品与型号

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|code|`TEXT NOT NULL UNIQUE`|唯一编码|
|name|`TEXT NOT NULL`|显示名称|
|spec|`TEXT NOT NULL DEFAULT ''`|规格|
|model|`TEXT NOT NULL DEFAULT ''`|型号|
|category_id|`INTEGER REFERENCES category(id)`|分类外键|
|unit_id|`INTEGER REFERENCES unit(id)`|单位外键|
|brand|`TEXT NOT NULL DEFAULT ''`|虚构品牌|
|origin|`TEXT NOT NULL DEFAULT ''`|产地|
|material_type|`TEXT NOT NULL DEFAULT 'goods' CHECK(material_type IN ('raw','semi','finished','goods'))`|物料类别|
|cost_method|`TEXT NOT NULL DEFAULT 'moving_avg' CHECK(cost_method IN ('moving_avg','fifo','manual'))`|移动平均/FIFO/手工；M0仅支持移动平均开账|
|purchase_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(purchase_price_cent>=0)`|进货价分|
|retail_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(retail_price_cent>=0)`|零售价分|
|safety_stock|`REAL NOT NULL DEFAULT 0 CHECK(safety_stock>=0)`|安全库存|
|batch_enabled|`INTEGER NOT NULL DEFAULT 0 CHECK(batch_enabled IN (0,1))`|批次启用|
|serial_enabled|`INTEGER NOT NULL DEFAULT 0 CHECK(serial_enabled IN (0,1))`|序列号启用|
|ext_attrs|`TEXT NOT NULL DEFAULT '{}' CHECK(json_valid(ext_attrs))`|传感器扩展属性 JSON|
|is_active|`INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))`|1启用/0停用（软删除）|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|updated_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|更新时间|


## role：角色

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|code|`TEXT NOT NULL UNIQUE`|唯一编码|
|name|`TEXT NOT NULL`|显示名称|


## permission：菜单权限

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|code|`TEXT NOT NULL UNIQUE`|唯一编码|
|name|`TEXT NOT NULL`|显示名称|


## role_permission：角色菜单授权

|字段|类型与约束|说明|
|---|---|---|
|role_id|`INTEGER NOT NULL REFERENCES role(id)`|角色外键|
|permission_id|`INTEGER NOT NULL REFERENCES permission(id)`|权限外键|
|表约束|`PRIMARY KEY(role_id,permission_id)`|完整约束见建表脚本|


## user：用户

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|username|`TEXT NOT NULL UNIQUE`|登录名|
|password_hash|`TEXT NOT NULL`|PBKDF2-SHA256 加盐密码摘要|
|role_id|`INTEGER NOT NULL REFERENCES role(id)`|角色外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|is_active|`INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))`|1启用/0停用（软删除）|


## session：登录会话（服务器端）

|字段|类型与约束|说明|
|---|---|---|
|token_hash|`TEXT PRIMARY KEY`|会话令牌 SHA256 摘要|
|user_id|`INTEGER NOT NULL REFERENCES user(id)`|用户外键|
|csrf_token|`TEXT NOT NULL`|防跨站请求令牌|
|expires_at|`INTEGER NOT NULL`|会话到期 Unix 秒|


## audit_log：操作日志

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|user_id|`INTEGER REFERENCES user(id)`|用户外键|
|action|`TEXT NOT NULL`|操作动作|
|bill_type|`TEXT NOT NULL DEFAULT ''`|单据类型|
|bill_id|`INTEGER`|所属单据外键|
|detail|`TEXT NOT NULL DEFAULT ''`|操作详情|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|


## bill_no_seq：单号流水

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|prefix|`TEXT NOT NULL`|编号前缀|
|date|`TEXT NOT NULL`|流水日期|
|seq|`INTEGER NOT NULL DEFAULT 0`|当日序号|
|表约束|`UNIQUE(prefix,date)`|完整约束见建表脚本|


## sys_config：系统配置

|字段|类型与约束|说明|
|---|---|---|
|key|`TEXT PRIMARY KEY`|配置键|
|value|`TEXT NOT NULL`|配置值|


## stock：库存结存

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|warehouse_id|`INTEGER NOT NULL REFERENCES warehouse(id)`|仓库外键|
|location_id|`INTEGER REFERENCES location(id)`|货位外键|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|avg_cost_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(avg_cost_cent>=0)`|库存单位平均成本（分，四舍五入）|
|total_cost_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(total_cost_cent>=0)`|库存总成本（分，精确保留汇总舍入结果）|


## stock_ledger：库存流水

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|warehouse_id|`INTEGER NOT NULL REFERENCES warehouse(id)`|仓库外键|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|bill_type|`TEXT NOT NULL`|单据类型|
|bill_id|`INTEGER NOT NULL`|所属单据外键|
|qty_in|`REAL NOT NULL DEFAULT 0 CHECK(qty_in>=0)`|入库数量|
|qty_out|`REAL NOT NULL DEFAULT 0 CHECK(qty_out>=0)`|出库数量|
|cost_cent|`INTEGER NOT NULL DEFAULT 0`|本次成本分|
|balance_qty|`REAL NOT NULL`|流水后结存数量|
|balance_cost_cent|`INTEGER NOT NULL`|流水后库存成本总额（分）|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|


## opening_balance：期初明细（开账前草稿，开账后锁定）

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|obj_type|`TEXT NOT NULL CHECK(obj_type IN ('stock','receivable','payable','cash'))`|期初类型|
|product_id|`INTEGER REFERENCES product(id)`|商品外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|account_id|`INTEGER REFERENCES account(id)`|账户外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_cost_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_cost_cent>=0)`|期初单位成本（分）|
|amount_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(amount_cent>=0)`|金额（分）|
|opening_date|`TEXT NOT NULL`|统一期初日期|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|表约束|`CHECK((obj_type='stock' AND product_id IS NOT NULL AND warehouse_id IS NOT NULL AND partner_id IS NULL AND account_id IS NULL) OR (obj_type IN ('receivable','payable') AND partner_id IS NOT NULL AND product_id IS NULL AND warehouse_id IS NULL AND account_id IS NULL) OR (obj_type='cash' AND account_id IS NOT NULL AND product_id IS NULL AND warehouse_id IS NULL AND partner_id IS NULL))`|完整约束见建表脚本|


## bom：BOM版本与模板

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|bom_type|`TEXT NOT NULL DEFAULT 'standard' CHECK(bom_type IN ('template','standard','customer','order'))`|模板/标准/客户/订单BOM|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|source_order_id|`INTEGER REFERENCES sales_order(id)`|源销售订单外键|
|version|`TEXT NOT NULL DEFAULT '1'`|版本号|
|is_active|`INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))`|1启用/0停用（软删除）|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|表约束|`UNIQUE(product_id,version)`|完整约束见建表脚本|


## bom_item：BOM用料

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bom_id|`INTEGER NOT NULL REFERENCES bom(id)`|BOM外键|
|material_id|`INTEGER NOT NULL REFERENCES product(id)`|物料外键|
|qty_per|`REAL NOT NULL CHECK(qty_per>0)`|BOM单位用量|
|loss_rate|`REAL NOT NULL DEFAULT 0 CHECK(loss_rate>=0)`|损耗比例|
|unit_id|`INTEGER REFERENCES unit(id)`|单位外键|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## bom_output：BOM多成品预留

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bom_id|`INTEGER NOT NULL REFERENCES bom(id)`|BOM外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL CHECK(qty>0)`|数量|
|cost_ratio|`REAL NOT NULL DEFAULT 1 CHECK(cost_ratio>=0)`|多成品成本分配比例|


## purchase_bill：进货单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|payable_cent|`INTEGER NOT NULL DEFAULT 0`|应付金额分|
|paid_cent|`INTEGER NOT NULL DEFAULT 0`|已付款分|


## purchase_item：进货单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES purchase_bill(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## purchase_return：进货退货单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|source_purchase_id|`INTEGER REFERENCES purchase_bill(id)`|源进货单外键|


## purchase_return_item：进货退货单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES purchase_return(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## purchase_order：进货订单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|delivery_date|`TEXT`|交货日期|


## purchase_order_item：进货订单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES purchase_order(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|received_qty|`REAL NOT NULL DEFAULT 0`|已入库数量|


## sales_bill：销售单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|receivable_cent|`INTEGER NOT NULL DEFAULT 0`|应收金额分|
|received_cent|`INTEGER NOT NULL DEFAULT 0`|已收款分|
|commission_rate|`REAL NOT NULL DEFAULT 0`|提成比例|


## sales_item：销售单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES sales_bill(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## sales_return：销售退货单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|source_sales_id|`INTEGER REFERENCES sales_bill(id)`|源销售单外键|


## sales_return_item：销售退货单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES sales_return(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## sales_order：销售订单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|delivery_date|`TEXT`|交货日期|
|order_status|`TEXT NOT NULL DEFAULT 'pending' CHECK(order_status IN ('pending','partial','complete'))`|订单执行状态|


## sales_order_item：销售订单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES sales_order(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|shipped_qty|`REAL NOT NULL DEFAULT 0`|已出库数量|


## transfer_bill：调拨单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|from_warehouse_id|`INTEGER NOT NULL REFERENCES warehouse(id)`|调出仓外键|
|to_warehouse_id|`INTEGER NOT NULL REFERENCES warehouse(id)`|调入仓外键|
|表约束|`CHECK(from_warehouse_id<>to_warehouse_id)`|完整约束见建表脚本|


## transfer_item：调拨单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES transfer_bill(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## stock_adjust：报损报溢单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|reason|`TEXT NOT NULL DEFAULT ''`|调整原因|
|direction|`TEXT NOT NULL CHECK(direction IN ('in','out'))`|业务方向，取值见约束|


## adjust_item：报损报溢单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES stock_adjust(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## stock_other：其他出入库单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|direction|`TEXT NOT NULL CHECK(direction IN ('in','out'))`|业务方向，取值见约束|


## other_item：其他出入库单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES stock_other(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## stock_count：盘点单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|


## count_item：盘点单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES stock_count(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|book_qty|`REAL NOT NULL DEFAULT 0`|账面数量|
|actual_qty|`REAL NOT NULL DEFAULT 0`|实盘数量|
|diff_qty|`REAL NOT NULL DEFAULT 0`|盘点差异数量|


## assemble_bill：组装拆卸单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|direction|`TEXT NOT NULL CHECK(direction IN ('assemble','disassemble'))`|业务方向，取值见约束|
|bom_id|`INTEGER REFERENCES bom(id)`|BOM外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|finished_qty|`REAL NOT NULL CHECK(finished_qty>0)`|已完工/成品数量|
|actual_loss|`REAL NOT NULL DEFAULT 0`|实际损耗数量|


## assemble_item：组装拆卸单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES assemble_bill(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## prod_task：生产任务单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|source_order_id|`INTEGER REFERENCES sales_order(id)`|源销售订单外键|
|bom_id|`INTEGER REFERENCES bom(id)`|BOM外键|
|planned_qty|`REAL NOT NULL DEFAULT 0`|计划数量|
|finished_qty|`REAL NOT NULL DEFAULT 0`|已完工/成品数量|
|task_status|`TEXT NOT NULL DEFAULT 'pending'`|任务执行状态|


## prod_task_item：生产任务单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES prod_task(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|planned_qty|`REAL NOT NULL DEFAULT 0`|计划数量|


## material_issue：领退料单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|task_id|`INTEGER NOT NULL REFERENCES prod_task(id)`|任务外键|
|direction|`TEXT NOT NULL CHECK(direction IN ('issue','return'))`|业务方向，取值见约束|


## issue_item：领退料单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES material_issue(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|required_qty|`REAL NOT NULL DEFAULT 0`|需求数量|
|issued_qty|`REAL NOT NULL DEFAULT 0`|实领数量|
|returned_qty|`REAL NOT NULL DEFAULT 0`|退回/收回数量|


## prod_finish：完工验收单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|task_id|`INTEGER NOT NULL REFERENCES prod_task(id)`|任务外键|
|qualified_qty|`REAL NOT NULL DEFAULT 0`|合格数量|
|rejected_qty|`REAL NOT NULL DEFAULT 0`|不合格数量|
|actual_loss|`REAL NOT NULL DEFAULT 0`|实际损耗数量|


## finish_item：完工验收单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES prod_finish(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## outsource_task：委外任务单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|process_id|`INTEGER REFERENCES process(id)`|工序外键|
|fee_unit_price_cent|`INTEGER NOT NULL DEFAULT 0`|加工费单价分|
|sent_qty|`REAL NOT NULL DEFAULT 0`|发出数量|
|returned_qty|`REAL NOT NULL DEFAULT 0`|退回/收回数量|
|settlement_status|`TEXT NOT NULL DEFAULT 'unpaid'`|结算状态|


## outsource_item：委外任务单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES outsource_task(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## outsource_finish：委外验收单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|task_id|`INTEGER NOT NULL REFERENCES outsource_task(id)`|任务外键|
|qualified_qty|`REAL NOT NULL DEFAULT 0`|合格数量|
|fee_amount_cent|`INTEGER NOT NULL DEFAULT 0`|加工费金额分|


## outsource_finish_item：委外验收单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES outsource_finish(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## qc_bill：质检单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|qc_type|`TEXT NOT NULL CHECK(qc_type IN ('raw','outsource','production'))`|原料/委外/生产检验|
|disposition|`TEXT CHECK(disposition IN ('accept','concession','reject'))`|接收/让步/拒收|


## qc_item：质检单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES qc_bill(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|sample_qty|`REAL NOT NULL DEFAULT 0`|抽检数量|
|qualified_qty|`REAL NOT NULL DEFAULT 0`|合格数量|
|rejected_qty|`REAL NOT NULL DEFAULT 0`|不合格数量|


## sales_quote：销售报价单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|valid_until|`TEXT`|报价有效期|


## sales_quote_item：销售报价单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES sales_quote(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## purchase_quote：采购询报价单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|valid_until|`TEXT`|报价有效期|


## purchase_quote_item：采购询报价单明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES purchase_quote(id)`|所属单据外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|qty|`REAL NOT NULL DEFAULT 0 CHECK(qty>=0)`|数量|
|unit_price_cent|`INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0)`|单价分|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|batch_no|`TEXT NOT NULL DEFAULT ''`|批次号，空串为无批次|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|


## receipt：收款单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|account_id|`INTEGER NOT NULL REFERENCES account(id)`|账户外键|
|allocated_cent|`INTEGER NOT NULL DEFAULT 0`|已核销金额分|
|payment_kind|`TEXT NOT NULL DEFAULT 'normal' CHECK(payment_kind IN ('normal','advance'))`|普通收付/预收预付|


## receipt_item：收付款核销明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES receipt(id)`|所属单据外键|
|sales_bill_id|`INTEGER REFERENCES sales_bill(id)`|销售单外键|
|purchase_bill_id|`INTEGER REFERENCES purchase_bill(id)`|进货单外键|
|outsource_finish_id|`INTEGER REFERENCES outsource_finish(id)`|委外验收单外键|
|opening_balance_id|`INTEGER REFERENCES opening_balance(id)`|期初明细外键|
|amount_cent|`INTEGER NOT NULL CHECK(amount_cent>0)`|金额（分）|
|表约束|`CHECK((sales_bill_id IS NOT NULL)+(purchase_bill_id IS NOT NULL)+(outsource_finish_id IS NOT NULL)+(opening_balance_id IS NOT NULL)=1)`|完整约束见建表脚本|


## payment：付款单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|account_id|`INTEGER NOT NULL REFERENCES account(id)`|账户外键|
|allocated_cent|`INTEGER NOT NULL DEFAULT 0`|已核销金额分|
|payment_kind|`TEXT NOT NULL DEFAULT 'normal' CHECK(payment_kind IN ('normal','advance'))`|普通收付/预收预付|


## payment_item：收付款核销明细

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_id|`INTEGER NOT NULL REFERENCES payment(id)`|所属单据外键|
|sales_bill_id|`INTEGER REFERENCES sales_bill(id)`|销售单外键|
|purchase_bill_id|`INTEGER REFERENCES purchase_bill(id)`|进货单外键|
|outsource_finish_id|`INTEGER REFERENCES outsource_finish(id)`|委外验收单外键|
|opening_balance_id|`INTEGER REFERENCES opening_balance(id)`|期初明细外键|
|amount_cent|`INTEGER NOT NULL CHECK(amount_cent>0)`|金额（分）|
|表约束|`CHECK((sales_bill_id IS NOT NULL)+(purchase_bill_id IS NOT NULL)+(outsource_finish_id IS NOT NULL)+(opening_balance_id IS NOT NULL)=1)`|完整约束见建表脚本|


## income_expense：收入费用单

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|bill_no|`TEXT NOT NULL UNIQUE`|单据编号|
|bill_date|`TEXT NOT NULL`|单据日期|
|status|`TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed'))`|单据状态|
|partner_id|`INTEGER REFERENCES partner(id)`|往来单位外键|
|warehouse_id|`INTEGER REFERENCES warehouse(id)`|仓库外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|total_amount_cent|`INTEGER NOT NULL DEFAULT 0`|单据合计分|
|remark|`TEXT NOT NULL DEFAULT ''`|备注|
|source_bill_type|`TEXT NOT NULL DEFAULT ''`|源单表类型，服务层白名单|
|source_bill_id|`INTEGER`|源单ID，须与源单类型配套；服务层校验|
|created_by|`INTEGER NOT NULL REFERENCES user(id)`|创建用户外键|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|
|audited_by|`INTEGER REFERENCES user(id)`|审核用户|
|audited_at|`TEXT`|审核时间|
|posted_at|`TEXT`|过账时间|
|print_count|`INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)`|打印次数|
|subject_id|`INTEGER NOT NULL REFERENCES expense_subject(id)`|费用科目外键|
|account_id|`INTEGER NOT NULL REFERENCES account(id)`|账户外键|
|direction|`TEXT NOT NULL CHECK(direction IN ('income','expense'))`|业务方向，取值见约束|


## process：工序预留

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|code|`TEXT NOT NULL UNIQUE`|唯一编码|
|name|`TEXT NOT NULL`|显示名称|
|piece_rate_cent|`INTEGER NOT NULL DEFAULT 0`|计件单价分|
|is_active|`INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))`|1启用/0停用（软删除）|


## work_ticket：工票预留

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|task_id|`INTEGER NOT NULL REFERENCES prod_task(id)`|任务外键|
|process_id|`INTEGER NOT NULL REFERENCES process(id)`|工序外键|
|employee_id|`INTEGER REFERENCES employee(id)`|职员外键|
|qty|`REAL NOT NULL DEFAULT 0`|数量|
|amount_cent|`INTEGER NOT NULL DEFAULT 0`|金额（分）|
|started_at|`TEXT`|实际开始时间|
|finished_at|`TEXT`|实际完成时间|


## mrp_run：MRP运算预留

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|task_id|`INTEGER REFERENCES prod_task(id)`|任务外键|
|status|`TEXT NOT NULL`|单据状态|
|parameters|`TEXT NOT NULL DEFAULT '{}' CHECK(json_valid(parameters))`|运算参数JSON|
|created_at|`TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP`|创建时间|


## mrp_item：MRP需求预留

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|run_id|`INTEGER NOT NULL REFERENCES mrp_run(id)`|MRP运算外键|
|product_id|`INTEGER NOT NULL REFERENCES product(id)`|商品外键|
|required_qty|`REAL NOT NULL DEFAULT 0`|需求数量|
|available_qty|`REAL NOT NULL DEFAULT 0`|可用数量|
|suggested_qty|`REAL NOT NULL DEFAULT 0`|建议采购/生产数量|


## production_schedule：排程预留

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|task_id|`INTEGER NOT NULL REFERENCES prod_task(id)`|任务外键|
|process_id|`INTEGER REFERENCES process(id)`|工序外键|
|planned_start|`TEXT`|计划开始时间|
|planned_end|`TEXT`|计划结束时间|
|resource_name|`TEXT NOT NULL DEFAULT ''`|生产资源|


## invoice_record：开票记录预留

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|purchase_bill_id|`INTEGER REFERENCES purchase_bill(id)`|进货单外键|
|sales_bill_id|`INTEGER REFERENCES sales_bill(id)`|销售单外键|
|invoice_no|`TEXT NOT NULL`|发票号码|
|amount_cent|`INTEGER NOT NULL`|金额（分）|
|invoice_date|`TEXT NOT NULL`|发票日期|
|status|`TEXT NOT NULL DEFAULT 'recorded'`|单据状态|
|表约束|`CHECK((purchase_bill_id IS NOT NULL)+(sales_bill_id IS NOT NULL)=1)`|完整约束见建表脚本|


## period_close：月年结存锁定期预留

|字段|类型与约束|说明|
|---|---|---|
|id|`INTEGER PRIMARY KEY`|主键|
|start_date|`TEXT NOT NULL`|锁定期开始|
|end_date|`TEXT NOT NULL`|锁定期结束|
|closed_by|`INTEGER NOT NULL REFERENCES user(id)`|结存操作用户|
|closed_at|`TEXT NOT NULL`|结存时间|
|表约束|`CHECK(start_date<=end_date)`|完整约束见建表脚本|

