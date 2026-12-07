-- 虚构测试 ERP；M0 全阶段结构；金额 INTEGER 分，数量 REAL。
PRAGMA foreign_keys=ON;
PRAGMA journal_mode=WAL;

-- 部门
CREATE TABLE IF NOT EXISTS "department" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  parent_id INTEGER REFERENCES department(id)
);

-- 职员
CREATE TABLE IF NOT EXISTS "employee" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  department_id INTEGER REFERENCES department(id),
  phone TEXT NOT NULL DEFAULT '',
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

-- 商品分类
CREATE TABLE IF NOT EXISTS "category" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  parent_id INTEGER REFERENCES category(id)
);

-- 单位
CREATE TABLE IF NOT EXISTS "unit" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
);

-- 往来单位（客户/供应商/加工商）
CREATE TABLE IF NOT EXISTS "partner" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  partner_type TEXT NOT NULL CHECK(partner_type IN ('customer','supplier','both','processor')),
  contact TEXT NOT NULL DEFAULT '',
  phone TEXT NOT NULL DEFAULT '',
  address TEXT NOT NULL DEFAULT '',
  tax_no TEXT NOT NULL DEFAULT '',
  bank_info TEXT NOT NULL DEFAULT '',
  credit_limit_cent INTEGER NOT NULL DEFAULT 0 CHECK(credit_limit_cent>=0),
  credit_days INTEGER NOT NULL DEFAULT 0 CHECK(credit_days>=0),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

-- 仓库
CREATE TABLE IF NOT EXISTS "warehouse" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  wh_type TEXT NOT NULL DEFAULT 'normal' CHECK(wh_type IN ('normal','workshop','outsourced')),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

-- 货位
CREATE TABLE IF NOT EXISTS "location" (
  id INTEGER PRIMARY KEY,
  warehouse_id INTEGER NOT NULL REFERENCES warehouse(id),
  code TEXT NOT NULL,
  name TEXT NOT NULL,
  UNIQUE(warehouse_id,code)
);

-- 现金银行账户
CREATE TABLE IF NOT EXISTS "account" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  account_type TEXT NOT NULL CHECK(account_type IN ('cash','bank')),
  opening_balance_cent INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

-- 费用科目
CREATE TABLE IF NOT EXISTS "expense_subject" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  parent_id INTEGER REFERENCES expense_subject(id)
);

-- 商品与型号
CREATE TABLE IF NOT EXISTS "product" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  spec TEXT NOT NULL DEFAULT '',
  model TEXT NOT NULL DEFAULT '',
  category_id INTEGER REFERENCES category(id),
  unit_id INTEGER REFERENCES unit(id),
  brand TEXT NOT NULL DEFAULT '',
  origin TEXT NOT NULL DEFAULT '',
  material_type TEXT NOT NULL DEFAULT 'goods' CHECK(material_type IN ('raw','semi','finished','goods')),
  cost_method TEXT NOT NULL DEFAULT 'moving_avg' CHECK(cost_method IN ('moving_avg','fifo','manual')),
  purchase_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(purchase_price_cent>=0),
  retail_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(retail_price_cent>=0),
  safety_stock REAL NOT NULL DEFAULT 0 CHECK(safety_stock>=0),
  batch_enabled INTEGER NOT NULL DEFAULT 0 CHECK(batch_enabled IN (0,1)),
  serial_enabled INTEGER NOT NULL DEFAULT 0 CHECK(serial_enabled IN (0,1)),
  ext_attrs TEXT NOT NULL DEFAULT '{}' CHECK(json_valid(ext_attrs)),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 角色
CREATE TABLE IF NOT EXISTS "role" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL
);

-- 菜单权限
CREATE TABLE IF NOT EXISTS "permission" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL
);

-- 角色菜单授权
CREATE TABLE IF NOT EXISTS "role_permission" (
  role_id INTEGER NOT NULL REFERENCES role(id),
  permission_id INTEGER NOT NULL REFERENCES permission(id),
  PRIMARY KEY(role_id,permission_id)
);

-- 用户
CREATE TABLE IF NOT EXISTS "user" (
  id INTEGER PRIMARY KEY,
  username TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  role_id INTEGER NOT NULL REFERENCES role(id),
  employee_id INTEGER REFERENCES employee(id),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

-- 登录会话（服务器端）
CREATE TABLE IF NOT EXISTS "session" (
  token_hash TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES user(id),
  csrf_token TEXT NOT NULL,
  expires_at INTEGER NOT NULL
);

-- 操作日志
CREATE TABLE IF NOT EXISTS "audit_log" (
  id INTEGER PRIMARY KEY,
  user_id INTEGER REFERENCES user(id),
  action TEXT NOT NULL,
  bill_type TEXT NOT NULL DEFAULT '',
  bill_id INTEGER,
  detail TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 单号流水
CREATE TABLE IF NOT EXISTS "bill_no_seq" (
  id INTEGER PRIMARY KEY,
  prefix TEXT NOT NULL,
  date TEXT NOT NULL,
  seq INTEGER NOT NULL DEFAULT 0,
  UNIQUE(prefix,date)
);

-- 系统配置
CREATE TABLE IF NOT EXISTS "sys_config" (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

-- 库存结存
CREATE TABLE IF NOT EXISTS "stock" (
  id INTEGER PRIMARY KEY,
  product_id INTEGER NOT NULL REFERENCES product(id),
  warehouse_id INTEGER NOT NULL REFERENCES warehouse(id),
  location_id INTEGER REFERENCES location(id),
  batch_no TEXT NOT NULL DEFAULT '',
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  avg_cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(avg_cost_cent>=0),
  total_cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(total_cost_cent>=0)
);

-- 库存流水
CREATE TABLE IF NOT EXISTS "stock_ledger" (
  id INTEGER PRIMARY KEY,
  product_id INTEGER NOT NULL REFERENCES product(id),
  warehouse_id INTEGER NOT NULL REFERENCES warehouse(id),
  batch_no TEXT NOT NULL DEFAULT '',
  bill_type TEXT NOT NULL,
  bill_id INTEGER NOT NULL,
  qty_in REAL NOT NULL DEFAULT 0 CHECK(qty_in>=0),
  qty_out REAL NOT NULL DEFAULT 0 CHECK(qty_out>=0),
  cost_cent INTEGER NOT NULL DEFAULT 0,
  balance_qty REAL NOT NULL,
  balance_cost_cent INTEGER NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 期初明细（开账前草稿，开账后锁定）
CREATE TABLE IF NOT EXISTS "opening_balance" (
  id INTEGER PRIMARY KEY,
  obj_type TEXT NOT NULL CHECK(obj_type IN ('stock','receivable','payable','cash')),
  product_id INTEGER REFERENCES product(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  partner_id INTEGER REFERENCES partner(id),
  account_id INTEGER REFERENCES account(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_cost_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0 CHECK(amount_cent>=0),
  opening_date TEXT NOT NULL,
  created_by INTEGER NOT NULL REFERENCES user(id),
  CHECK((obj_type='stock' AND product_id IS NOT NULL AND warehouse_id IS NOT NULL AND partner_id IS NULL AND account_id IS NULL) OR (obj_type IN ('receivable','payable') AND partner_id IS NOT NULL AND product_id IS NULL AND warehouse_id IS NULL AND account_id IS NULL) OR (obj_type='cash' AND account_id IS NOT NULL AND product_id IS NULL AND warehouse_id IS NULL AND partner_id IS NULL))
);

-- BOM版本与模板
CREATE TABLE IF NOT EXISTS "bom" (
  id INTEGER PRIMARY KEY,
  product_id INTEGER NOT NULL REFERENCES product(id),
  bom_type TEXT NOT NULL DEFAULT 'standard' CHECK(bom_type IN ('template','standard','customer','order')),
  partner_id INTEGER REFERENCES partner(id),
  source_order_id INTEGER REFERENCES sales_order(id),
  version TEXT NOT NULL DEFAULT '1',
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  remark TEXT NOT NULL DEFAULT '',
  UNIQUE(product_id,version)
);

-- BOM用料
CREATE TABLE IF NOT EXISTS "bom_item" (
  id INTEGER PRIMARY KEY,
  bom_id INTEGER NOT NULL REFERENCES bom(id),
  material_id INTEGER NOT NULL REFERENCES product(id),
  qty_per REAL NOT NULL CHECK(qty_per>0),
  loss_rate REAL NOT NULL DEFAULT 0 CHECK(loss_rate>=0),
  unit_id INTEGER REFERENCES unit(id),
  remark TEXT NOT NULL DEFAULT ''
);

-- BOM多成品预留
CREATE TABLE IF NOT EXISTS "bom_output" (
  id INTEGER PRIMARY KEY,
  bom_id INTEGER NOT NULL REFERENCES bom(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL CHECK(qty>0),
  cost_ratio REAL NOT NULL DEFAULT 1 CHECK(cost_ratio>=0)
);

-- 进货单
CREATE TABLE IF NOT EXISTS "purchase_bill" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  payable_cent INTEGER NOT NULL DEFAULT 0,
  paid_cent INTEGER NOT NULL DEFAULT 0
);

-- 进货单明细
CREATE TABLE IF NOT EXISTS "purchase_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES purchase_bill(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 进货退货单
CREATE TABLE IF NOT EXISTS "purchase_return" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  source_purchase_id INTEGER REFERENCES purchase_bill(id)
);

-- 进货退货单明细
CREATE TABLE IF NOT EXISTS "purchase_return_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES purchase_return(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 进货订单
CREATE TABLE IF NOT EXISTS "purchase_order" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  delivery_date TEXT
);

-- 进货订单明细
CREATE TABLE IF NOT EXISTS "purchase_order_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES purchase_order(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT '',
  received_qty REAL NOT NULL DEFAULT 0
);

-- 销售单
CREATE TABLE IF NOT EXISTS "sales_bill" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  receivable_cent INTEGER NOT NULL DEFAULT 0,
  received_cent INTEGER NOT NULL DEFAULT 0,
  commission_rate REAL NOT NULL DEFAULT 0
);

-- 销售单明细
CREATE TABLE IF NOT EXISTS "sales_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES sales_bill(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 销售退货单
CREATE TABLE IF NOT EXISTS "sales_return" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  source_sales_id INTEGER REFERENCES sales_bill(id)
);

-- 销售退货单明细
CREATE TABLE IF NOT EXISTS "sales_return_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES sales_return(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 销售订单
CREATE TABLE IF NOT EXISTS "sales_order" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  delivery_date TEXT,
  order_status TEXT NOT NULL DEFAULT 'pending' CHECK(order_status IN ('pending','partial','complete'))
);

-- 销售订单明细
CREATE TABLE IF NOT EXISTS "sales_order_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES sales_order(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT '',
  shipped_qty REAL NOT NULL DEFAULT 0
);

-- 调拨单
CREATE TABLE IF NOT EXISTS "transfer_bill" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  from_warehouse_id INTEGER NOT NULL REFERENCES warehouse(id),
  to_warehouse_id INTEGER NOT NULL REFERENCES warehouse(id),
  CHECK(from_warehouse_id<>to_warehouse_id)
);

-- 调拨单明细
CREATE TABLE IF NOT EXISTS "transfer_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES transfer_bill(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 报损报溢单
CREATE TABLE IF NOT EXISTS "stock_adjust" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  reason TEXT NOT NULL DEFAULT '',
  direction TEXT NOT NULL CHECK(direction IN ('in','out'))
);

-- 报损报溢单明细
CREATE TABLE IF NOT EXISTS "adjust_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES stock_adjust(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 其他出入库单
CREATE TABLE IF NOT EXISTS "stock_other" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  direction TEXT NOT NULL CHECK(direction IN ('in','out'))
);

-- 其他出入库单明细
CREATE TABLE IF NOT EXISTS "other_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES stock_other(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 盘点单
CREATE TABLE IF NOT EXISTS "stock_count" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0)
);

-- 盘点单明细
CREATE TABLE IF NOT EXISTS "count_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES stock_count(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT '',
  book_qty REAL NOT NULL DEFAULT 0,
  actual_qty REAL NOT NULL DEFAULT 0,
  diff_qty REAL NOT NULL DEFAULT 0
);

-- 组装拆卸单
CREATE TABLE IF NOT EXISTS "assemble_bill" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  direction TEXT NOT NULL CHECK(direction IN ('assemble','disassemble')),
  bom_id INTEGER REFERENCES bom(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  finished_qty REAL NOT NULL CHECK(finished_qty>0),
  actual_loss REAL NOT NULL DEFAULT 0
);

-- 组装拆卸单明细
CREATE TABLE IF NOT EXISTS "assemble_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES assemble_bill(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 生产任务单
CREATE TABLE IF NOT EXISTS "prod_task" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  source_order_id INTEGER REFERENCES sales_order(id),
  bom_id INTEGER REFERENCES bom(id),
  planned_qty REAL NOT NULL DEFAULT 0,
  finished_qty REAL NOT NULL DEFAULT 0,
  task_status TEXT NOT NULL DEFAULT 'pending'
);

-- 生产任务单明细
CREATE TABLE IF NOT EXISTS "prod_task_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES prod_task(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT '',
  planned_qty REAL NOT NULL DEFAULT 0
);

-- 领退料单
CREATE TABLE IF NOT EXISTS "material_issue" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  task_id INTEGER NOT NULL REFERENCES prod_task(id),
  direction TEXT NOT NULL CHECK(direction IN ('issue','return'))
);

-- 领退料单明细
CREATE TABLE IF NOT EXISTS "issue_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES material_issue(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT '',
  required_qty REAL NOT NULL DEFAULT 0,
  issued_qty REAL NOT NULL DEFAULT 0,
  returned_qty REAL NOT NULL DEFAULT 0
);

-- 完工验收单
CREATE TABLE IF NOT EXISTS "prod_finish" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  task_id INTEGER NOT NULL REFERENCES prod_task(id),
  qualified_qty REAL NOT NULL DEFAULT 0,
  rejected_qty REAL NOT NULL DEFAULT 0,
  actual_loss REAL NOT NULL DEFAULT 0
);

-- 完工验收单明细
CREATE TABLE IF NOT EXISTS "finish_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES prod_finish(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 委外任务单
CREATE TABLE IF NOT EXISTS "outsource_task" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  process_id INTEGER REFERENCES process(id),
  fee_unit_price_cent INTEGER NOT NULL DEFAULT 0,
  sent_qty REAL NOT NULL DEFAULT 0,
  returned_qty REAL NOT NULL DEFAULT 0,
  settlement_status TEXT NOT NULL DEFAULT 'unpaid'
);

-- 委外任务单明细
CREATE TABLE IF NOT EXISTS "outsource_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES outsource_task(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 委外验收单
CREATE TABLE IF NOT EXISTS "outsource_finish" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  task_id INTEGER NOT NULL REFERENCES outsource_task(id),
  qualified_qty REAL NOT NULL DEFAULT 0,
  fee_amount_cent INTEGER NOT NULL DEFAULT 0
);

-- 委外验收单明细
CREATE TABLE IF NOT EXISTS "outsource_finish_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES outsource_finish(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 质检单
CREATE TABLE IF NOT EXISTS "qc_bill" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  qc_type TEXT NOT NULL CHECK(qc_type IN ('raw','outsource','production')),
  disposition TEXT CHECK(disposition IN ('accept','concession','reject'))
);

-- 质检单明细
CREATE TABLE IF NOT EXISTS "qc_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES qc_bill(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT '',
  sample_qty REAL NOT NULL DEFAULT 0,
  qualified_qty REAL NOT NULL DEFAULT 0,
  rejected_qty REAL NOT NULL DEFAULT 0
);

-- 销售报价单
CREATE TABLE IF NOT EXISTS "sales_quote" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  valid_until TEXT
);

-- 销售报价单明细
CREATE TABLE IF NOT EXISTS "sales_quote_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES sales_quote(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 采购询报价单
CREATE TABLE IF NOT EXISTS "purchase_quote" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  valid_until TEXT
);

-- 采购询报价单明细
CREATE TABLE IF NOT EXISTS "purchase_quote_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES purchase_quote(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

-- 收款单
CREATE TABLE IF NOT EXISTS "receipt" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  account_id INTEGER NOT NULL REFERENCES account(id),
  allocated_cent INTEGER NOT NULL DEFAULT 0,
  payment_kind TEXT NOT NULL DEFAULT 'normal' CHECK(payment_kind IN ('normal','advance'))
);

-- 收付款核销明细
CREATE TABLE IF NOT EXISTS "receipt_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES receipt(id),
  sales_bill_id INTEGER REFERENCES sales_bill(id),
  purchase_bill_id INTEGER REFERENCES purchase_bill(id),
  outsource_finish_id INTEGER REFERENCES outsource_finish(id),
  opening_balance_id INTEGER REFERENCES opening_balance(id),
  amount_cent INTEGER NOT NULL CHECK(amount_cent>0),
  CHECK((sales_bill_id IS NOT NULL)+(purchase_bill_id IS NOT NULL)+(outsource_finish_id IS NOT NULL)+(opening_balance_id IS NOT NULL)=1)
);

-- 付款单
CREATE TABLE IF NOT EXISTS "payment" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  account_id INTEGER NOT NULL REFERENCES account(id),
  allocated_cent INTEGER NOT NULL DEFAULT 0,
  payment_kind TEXT NOT NULL DEFAULT 'normal' CHECK(payment_kind IN ('normal','advance'))
);

-- 收付款核销明细
CREATE TABLE IF NOT EXISTS "payment_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES payment(id),
  sales_bill_id INTEGER REFERENCES sales_bill(id),
  purchase_bill_id INTEGER REFERENCES purchase_bill(id),
  outsource_finish_id INTEGER REFERENCES outsource_finish(id),
  opening_balance_id INTEGER REFERENCES opening_balance(id),
  amount_cent INTEGER NOT NULL CHECK(amount_cent>0),
  CHECK((sales_bill_id IS NOT NULL)+(purchase_bill_id IS NOT NULL)+(outsource_finish_id IS NOT NULL)+(opening_balance_id IS NOT NULL)=1)
);

-- 收入费用单
CREATE TABLE IF NOT EXISTS "income_expense" (
  id INTEGER PRIMARY KEY,
  bill_no TEXT NOT NULL UNIQUE,
  bill_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','audited','posted','cancelled','reversed')),
  partner_id INTEGER REFERENCES partner(id),
  warehouse_id INTEGER REFERENCES warehouse(id),
  employee_id INTEGER REFERENCES employee(id),
  total_amount_cent INTEGER NOT NULL DEFAULT 0,
  remark TEXT NOT NULL DEFAULT '',
  source_bill_type TEXT NOT NULL DEFAULT '',
  source_bill_id INTEGER,
  created_by INTEGER NOT NULL REFERENCES user(id),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  audited_by INTEGER REFERENCES user(id),
  audited_at TEXT,
  posted_at TEXT,
  print_count INTEGER NOT NULL DEFAULT 0 CHECK(print_count>=0),
  subject_id INTEGER NOT NULL REFERENCES expense_subject(id),
  account_id INTEGER NOT NULL REFERENCES account(id),
  direction TEXT NOT NULL CHECK(direction IN ('income','expense'))
);

-- 工序预留
CREATE TABLE IF NOT EXISTS "process" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  piece_rate_cent INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

-- 工票预留
CREATE TABLE IF NOT EXISTS "work_ticket" (
  id INTEGER PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES prod_task(id),
  process_id INTEGER NOT NULL REFERENCES process(id),
  employee_id INTEGER REFERENCES employee(id),
  qty REAL NOT NULL DEFAULT 0,
  amount_cent INTEGER NOT NULL DEFAULT 0,
  started_at TEXT,
  finished_at TEXT
);

-- MRP运算预留
CREATE TABLE IF NOT EXISTS "mrp_run" (
  id INTEGER PRIMARY KEY,
  task_id INTEGER REFERENCES prod_task(id),
  status TEXT NOT NULL,
  parameters TEXT NOT NULL DEFAULT '{}' CHECK(json_valid(parameters)),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- MRP需求预留
CREATE TABLE IF NOT EXISTS "mrp_item" (
  id INTEGER PRIMARY KEY,
  run_id INTEGER NOT NULL REFERENCES mrp_run(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  required_qty REAL NOT NULL DEFAULT 0,
  available_qty REAL NOT NULL DEFAULT 0,
  suggested_qty REAL NOT NULL DEFAULT 0
);

-- 排程预留
CREATE TABLE IF NOT EXISTS "production_schedule" (
  id INTEGER PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES prod_task(id),
  process_id INTEGER REFERENCES process(id),
  planned_start TEXT,
  planned_end TEXT,
  resource_name TEXT NOT NULL DEFAULT ''
);

-- 开票记录预留
CREATE TABLE IF NOT EXISTS "invoice_record" (
  id INTEGER PRIMARY KEY,
  purchase_bill_id INTEGER REFERENCES purchase_bill(id),
  sales_bill_id INTEGER REFERENCES sales_bill(id),
  invoice_no TEXT NOT NULL,
  amount_cent INTEGER NOT NULL,
  invoice_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'recorded',
  CHECK((purchase_bill_id IS NOT NULL)+(sales_bill_id IS NOT NULL)=1)
);

-- 月年结存锁定期预留
CREATE TABLE IF NOT EXISTS "period_close" (
  id INTEGER PRIMARY KEY,
  start_date TEXT NOT NULL,
  end_date TEXT NOT NULL,
  closed_by INTEGER NOT NULL REFERENCES user(id),
  closed_at TEXT NOT NULL,
  CHECK(start_date<=end_date)
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_stock_dimension ON stock(product_id,warehouse_id,COALESCE(location_id,0),batch_no);
CREATE UNIQUE INDEX IF NOT EXISTS uq_opening_stock ON opening_balance(product_id,warehouse_id) WHERE obj_type='stock';
CREATE UNIQUE INDEX IF NOT EXISTS uq_opening_partner ON opening_balance(obj_type,partner_id) WHERE obj_type IN ('receivable','payable');
CREATE UNIQUE INDEX IF NOT EXISTS uq_opening_cash ON opening_balance(account_id) WHERE obj_type='cash';
CREATE INDEX IF NOT EXISTS ix_stock_ledger_source ON stock_ledger(bill_type,bill_id);
CREATE INDEX IF NOT EXISTS ix_session_expiry ON session(expires_at);
CREATE INDEX IF NOT EXISTS ix_audit_time ON audit_log(created_at);
CREATE VIEW IF NOT EXISTS receivable AS SELECT partner_id, SUM(amount_cent) balance_cent FROM (
 SELECT partner_id,amount_cent FROM opening_balance WHERE obj_type='receivable' AND (SELECT value FROM sys_config WHERE key='opened')='1'
 UNION ALL SELECT partner_id,receivable_cent-received_cent FROM sales_bill WHERE status='posted'
 UNION ALL SELECT partner_id,-total_amount_cent FROM sales_return WHERE status='posted'
 UNION ALL SELECT r.partner_id,-i.amount_cent FROM receipt_item i JOIN receipt r ON r.id=i.bill_id WHERE r.status='posted' AND i.opening_balance_id IS NOT NULL
) GROUP BY partner_id;
CREATE VIEW IF NOT EXISTS payable AS SELECT partner_id,SUM(amount_cent) balance_cent FROM (
 SELECT partner_id,amount_cent FROM opening_balance WHERE obj_type='payable' AND (SELECT value FROM sys_config WHERE key='opened')='1'
 UNION ALL SELECT partner_id,payable_cent-paid_cent FROM purchase_bill WHERE status='posted'
 UNION ALL SELECT partner_id,-total_amount_cent FROM purchase_return WHERE status='posted'
 UNION ALL SELECT partner_id,fee_amount_cent FROM outsource_finish WHERE status='posted'
 UNION ALL SELECT p.partner_id,-i.amount_cent FROM payment_item i JOIN payment p ON p.id=i.bill_id WHERE p.status='posted' AND (i.opening_balance_id IS NOT NULL OR i.outsource_finish_id IS NOT NULL)
) GROUP BY partner_id;
CREATE TRIGGER IF NOT EXISTS lock_opening_balance_insert BEFORE INSERT ON opening_balance WHEN (SELECT value FROM sys_config WHERE key='opened')='1' BEGIN SELECT RAISE(ABORT,'期初已开账，不可修改'); END;
CREATE TRIGGER IF NOT EXISTS lock_opening_balance_update BEFORE UPDATE ON opening_balance WHEN (SELECT value FROM sys_config WHERE key='opened')='1' BEGIN SELECT RAISE(ABORT,'期初已开账，不可修改'); END;
CREATE TRIGGER IF NOT EXISTS lock_opening_balance_delete BEFORE DELETE ON opening_balance WHEN (SELECT value FROM sys_config WHERE key='opened')='1' BEGIN SELECT RAISE(ABORT,'期初已开账，不可修改'); END;
CREATE TRIGGER IF NOT EXISTS lock_cost_method BEFORE UPDATE OF cost_method ON product WHEN (SELECT value FROM sys_config WHERE key='opened')='1' AND NEW.cost_method<>OLD.cost_method BEGIN SELECT RAISE(ABORT,'开账后成本算法锁定'); END;
CREATE TRIGGER IF NOT EXISTS prevent_reopen BEFORE UPDATE OF value ON sys_config WHEN OLD.key='opened' AND OLD.value='1' AND NEW.value<>'1' BEGIN SELECT RAISE(ABORT,'不可重复或撤销开账'); END;
