-- M1完整结构快照，仅DDL，无种子或业务数据
PRAGMA foreign_keys=ON;
PRAGMA journal_mode=WAL;
CREATE TABLE "account" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  account_type TEXT NOT NULL CHECK(account_type IN ('cash','bank')),
  opening_balance_cent INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

CREATE TABLE "adjust_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES stock_adjust(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
, cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(cost_cent>=0));

CREATE TABLE "assemble_bill" (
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

CREATE TABLE "assemble_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES assemble_bill(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

CREATE TABLE "audit_log" (
  id INTEGER PRIMARY KEY,
  user_id INTEGER REFERENCES user(id),
  action TEXT NOT NULL,
  bill_type TEXT NOT NULL DEFAULT '',
  bill_id INTEGER,
  detail TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE "bill_no_seq" (
  id INTEGER PRIMARY KEY,
  prefix TEXT NOT NULL,
  date TEXT NOT NULL,
  seq INTEGER NOT NULL DEFAULT 0,
  UNIQUE(prefix,date)
);

CREATE TABLE "bom" (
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

CREATE TABLE "bom_item" (
  id INTEGER PRIMARY KEY,
  bom_id INTEGER NOT NULL REFERENCES bom(id),
  material_id INTEGER NOT NULL REFERENCES product(id),
  qty_per REAL NOT NULL CHECK(qty_per>0),
  loss_rate REAL NOT NULL DEFAULT 0 CHECK(loss_rate>=0),
  unit_id INTEGER REFERENCES unit(id),
  remark TEXT NOT NULL DEFAULT ''
);

CREATE TABLE "bom_output" (
  id INTEGER PRIMARY KEY,
  bom_id INTEGER NOT NULL REFERENCES bom(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL CHECK(qty>0),
  cost_ratio REAL NOT NULL DEFAULT 1 CHECK(cost_ratio>=0)
);

CREATE TABLE "category" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  parent_id INTEGER REFERENCES category(id)
);

CREATE TABLE "count_item" (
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

CREATE TABLE "department" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  parent_id INTEGER REFERENCES department(id)
);

CREATE TABLE "employee" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  department_id INTEGER REFERENCES department(id),
  phone TEXT NOT NULL DEFAULT '',
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

CREATE TABLE "expense_subject" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  parent_id INTEGER REFERENCES expense_subject(id)
);

CREATE TABLE "finish_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES prod_finish(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

CREATE TABLE "income_expense" (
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

CREATE TABLE "invoice_record" (
  id INTEGER PRIMARY KEY,
  purchase_bill_id INTEGER REFERENCES purchase_bill(id),
  sales_bill_id INTEGER REFERENCES sales_bill(id),
  invoice_no TEXT NOT NULL,
  amount_cent INTEGER NOT NULL,
  invoice_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'recorded',
  CHECK((purchase_bill_id IS NOT NULL)+(sales_bill_id IS NOT NULL)=1)
);

CREATE TABLE "issue_item" (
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

CREATE TABLE "location" (
  id INTEGER PRIMARY KEY,
  warehouse_id INTEGER NOT NULL REFERENCES warehouse(id),
  code TEXT NOT NULL,
  name TEXT NOT NULL,
  UNIQUE(warehouse_id,code)
);

CREATE TABLE "material_issue" (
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

CREATE TABLE "mrp_item" (
  id INTEGER PRIMARY KEY,
  run_id INTEGER NOT NULL REFERENCES mrp_run(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  required_qty REAL NOT NULL DEFAULT 0,
  available_qty REAL NOT NULL DEFAULT 0,
  suggested_qty REAL NOT NULL DEFAULT 0
);

CREATE TABLE "mrp_run" (
  id INTEGER PRIMARY KEY,
  task_id INTEGER REFERENCES prod_task(id),
  status TEXT NOT NULL,
  parameters TEXT NOT NULL DEFAULT '{}' CHECK(json_valid(parameters)),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE "opening_balance" (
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

CREATE TABLE "other_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES stock_other(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
, cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(cost_cent>=0));

CREATE TABLE "outsource_finish" (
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

CREATE TABLE "outsource_finish_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES outsource_finish(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

CREATE TABLE "outsource_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES outsource_task(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

CREATE TABLE "outsource_task" (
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

CREATE TABLE "partner" (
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

CREATE TABLE "payment" (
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
, settlement_kind TEXT NOT NULL DEFAULT 'normal' CHECK(settlement_kind IN ('normal','refund')));

CREATE TABLE "payment_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES payment(id),
  sales_bill_id INTEGER REFERENCES sales_bill(id),
  purchase_bill_id INTEGER REFERENCES purchase_bill(id),
  outsource_finish_id INTEGER REFERENCES outsource_finish(id),
  opening_balance_id INTEGER REFERENCES opening_balance(id),
  amount_cent INTEGER NOT NULL CHECK(amount_cent>0),
  CHECK((sales_bill_id IS NOT NULL)+(purchase_bill_id IS NOT NULL)+(outsource_finish_id IS NOT NULL)+(opening_balance_id IS NOT NULL)=1)
);

CREATE TABLE "period_close" (
  id INTEGER PRIMARY KEY,
  start_date TEXT NOT NULL,
  end_date TEXT NOT NULL,
  closed_by INTEGER NOT NULL REFERENCES user(id),
  closed_at TEXT NOT NULL,
  CHECK(start_date<=end_date)
);

CREATE TABLE "permission" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL
);

CREATE TABLE "process" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  piece_rate_cent INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

CREATE TABLE "prod_finish" (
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

CREATE TABLE "prod_task" (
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

CREATE TABLE "prod_task_item" (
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

CREATE TABLE "product" (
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

CREATE TABLE "production_schedule" (
  id INTEGER PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES prod_task(id),
  process_id INTEGER REFERENCES process(id),
  planned_start TEXT,
  planned_end TEXT,
  resource_name TEXT NOT NULL DEFAULT ''
);

CREATE TABLE "purchase_bill" (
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

CREATE TABLE "purchase_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES purchase_bill(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
, cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(cost_cent>=0), source_item_id INTEGER REFERENCES purchase_order_item(id));

CREATE TABLE "purchase_order" (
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

CREATE TABLE "purchase_order_item" (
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

CREATE TABLE "purchase_quote" (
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

CREATE TABLE "purchase_quote_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES purchase_quote(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

CREATE TABLE "purchase_return" (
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

CREATE TABLE "purchase_return_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES purchase_return(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
, cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(cost_cent>=0), source_item_id INTEGER REFERENCES purchase_item(id));

CREATE TABLE "qc_bill" (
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

CREATE TABLE "qc_item" (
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

CREATE TABLE "receipt" (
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
, settlement_kind TEXT NOT NULL DEFAULT 'normal' CHECK(settlement_kind IN ('normal','refund')));

CREATE TABLE "receipt_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES receipt(id),
  sales_bill_id INTEGER REFERENCES sales_bill(id),
  purchase_bill_id INTEGER REFERENCES purchase_bill(id),
  outsource_finish_id INTEGER REFERENCES outsource_finish(id),
  opening_balance_id INTEGER REFERENCES opening_balance(id),
  amount_cent INTEGER NOT NULL CHECK(amount_cent>0),
  CHECK((sales_bill_id IS NOT NULL)+(purchase_bill_id IS NOT NULL)+(outsource_finish_id IS NOT NULL)+(opening_balance_id IS NOT NULL)=1)
);

CREATE TABLE "role" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL
);

CREATE TABLE "role_permission" (
  role_id INTEGER NOT NULL REFERENCES role(id),
  permission_id INTEGER NOT NULL REFERENCES permission(id),
  PRIMARY KEY(role_id,permission_id)
);

CREATE TABLE "sales_bill" (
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

CREATE TABLE "sales_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES sales_bill(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
, cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(cost_cent>=0), source_item_id INTEGER REFERENCES sales_order_item(id));

CREATE TABLE "sales_order" (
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

CREATE TABLE "sales_order_item" (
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

CREATE TABLE "sales_quote" (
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

CREATE TABLE "sales_quote_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES sales_quote(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
);

CREATE TABLE "sales_return" (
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

CREATE TABLE "sales_return_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES sales_return(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
, cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(cost_cent>=0), source_item_id INTEGER REFERENCES sales_item(id));

CREATE TABLE "session" (
  token_hash TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES user(id),
  csrf_token TEXT NOT NULL,
  expires_at INTEGER NOT NULL
);

CREATE TABLE "stock" (
  id INTEGER PRIMARY KEY,
  product_id INTEGER NOT NULL REFERENCES product(id),
  warehouse_id INTEGER NOT NULL REFERENCES warehouse(id),
  location_id INTEGER REFERENCES location(id),
  batch_no TEXT NOT NULL DEFAULT '',
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  avg_cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(avg_cost_cent>=0),
  total_cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(total_cost_cent>=0)
);

CREATE TABLE "stock_adjust" (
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

CREATE TABLE "stock_count" (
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

CREATE TABLE "stock_ledger" (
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

CREATE TABLE "stock_other" (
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

CREATE TABLE "sys_config" (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

CREATE TABLE "transfer_bill" (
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

CREATE TABLE "transfer_item" (
  id INTEGER PRIMARY KEY,
  bill_id INTEGER NOT NULL REFERENCES transfer_bill(id),
  product_id INTEGER NOT NULL REFERENCES product(id),
  qty REAL NOT NULL DEFAULT 0 CHECK(qty>=0),
  unit_price_cent INTEGER NOT NULL DEFAULT 0 CHECK(unit_price_cent>=0),
  amount_cent INTEGER NOT NULL DEFAULT 0,
  batch_no TEXT NOT NULL DEFAULT '',
  remark TEXT NOT NULL DEFAULT ''
, cost_cent INTEGER NOT NULL DEFAULT 0 CHECK(cost_cent>=0));

CREATE TABLE "unit" (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
);

CREATE TABLE "user" (
  id INTEGER PRIMARY KEY,
  username TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  role_id INTEGER NOT NULL REFERENCES role(id),
  employee_id INTEGER REFERENCES employee(id),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

CREATE TABLE "warehouse" (
  id INTEGER PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  wh_type TEXT NOT NULL DEFAULT 'normal' CHECK(wh_type IN ('normal','workshop','outsourced')),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1))
);

CREATE TABLE "work_ticket" (
  id INTEGER PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES prod_task(id),
  process_id INTEGER NOT NULL REFERENCES process(id),
  employee_id INTEGER REFERENCES employee(id),
  qty REAL NOT NULL DEFAULT 0,
  amount_cent INTEGER NOT NULL DEFAULT 0,
  started_at TEXT,
  finished_at TEXT
);

CREATE INDEX ix_audit_time ON audit_log(created_at);

CREATE INDEX ix_session_expiry ON session(expires_at);

CREATE INDEX ix_stock_ledger_source ON stock_ledger(bill_type,bill_id);

CREATE UNIQUE INDEX uq_opening_cash ON opening_balance(account_id) WHERE obj_type='cash';

CREATE UNIQUE INDEX uq_opening_partner ON opening_balance(obj_type,partner_id) WHERE obj_type IN ('receivable','payable');

CREATE UNIQUE INDEX uq_opening_stock ON opening_balance(product_id,warehouse_id) WHERE obj_type='stock';

CREATE UNIQUE INDEX uq_stock_dimension ON stock(product_id,warehouse_id,COALESCE(location_id,0),batch_no);

CREATE VIEW account_balance AS SELECT id account_id,opening_balance_cent
 +COALESCE((SELECT SUM(total_amount_cent) FROM receipt WHERE account_id=a.id AND status='posted'),0)
 -COALESCE((SELECT SUM(total_amount_cent) FROM payment WHERE account_id=a.id AND status='posted'),0)
 +COALESCE((SELECT SUM(CASE WHEN direction='income' THEN total_amount_cent ELSE -total_amount_cent END) FROM income_expense WHERE account_id=a.id AND status='posted'),0) balance_cent FROM account a;

CREATE VIEW partner_ledger AS
 SELECT partner_id,obj_type side,amount_cent delta_cent,opening_date bill_date,'期初' bill_no,'opening_balance' bill_type,id bill_id FROM opening_balance WHERE obj_type IN ('receivable','payable') AND (SELECT value FROM sys_config WHERE key='opened')='1'
 UNION ALL SELECT partner_id,'receivable',total_amount_cent,bill_date,bill_no,'sales_bill',id FROM sales_bill WHERE status='posted'
 UNION ALL SELECT partner_id,'receivable',-total_amount_cent,bill_date,bill_no,'sales_return',id FROM sales_return WHERE status='posted'
 UNION ALL SELECT partner_id,'payable',total_amount_cent,bill_date,bill_no,'purchase_bill',id FROM purchase_bill WHERE status='posted'
 UNION ALL SELECT partner_id,'payable',-total_amount_cent,bill_date,bill_no,'purchase_return',id FROM purchase_return WHERE status='posted'
 UNION ALL SELECT partner_id,'payable',fee_amount_cent,bill_date,bill_no,'outsource_finish',id FROM outsource_finish WHERE status='posted'
 UNION ALL SELECT partner_id,CASE WHEN settlement_kind='normal' THEN 'receivable' ELSE 'payable' END,CASE WHEN settlement_kind='normal' THEN -total_amount_cent ELSE total_amount_cent END,bill_date,bill_no,'receipt',id FROM receipt WHERE status='posted'
 UNION ALL SELECT partner_id,CASE WHEN settlement_kind='normal' THEN 'payable' ELSE 'receivable' END,CASE WHEN settlement_kind='normal' THEN -total_amount_cent ELSE total_amount_cent END,bill_date,bill_no,'payment',id FROM payment WHERE status='posted';

CREATE VIEW payable AS SELECT partner_id,SUM(delta_cent) balance_cent FROM partner_ledger WHERE side='payable' GROUP BY partner_id;

CREATE VIEW receivable AS SELECT partner_id,SUM(delta_cent) balance_cent FROM partner_ledger WHERE side='receivable' GROUP BY partner_id;

CREATE TRIGGER lock_cost_method BEFORE UPDATE OF cost_method ON product WHEN (SELECT value FROM sys_config WHERE key='opened')='1' AND NEW.cost_method<>OLD.cost_method BEGIN SELECT RAISE(ABORT,'开账后成本算法锁定'); END;

CREATE TRIGGER lock_opening_balance_delete BEFORE DELETE ON opening_balance WHEN (SELECT value FROM sys_config WHERE key='opened')='1' BEGIN SELECT RAISE(ABORT,'期初已开账，不可修改'); END;

CREATE TRIGGER lock_opening_balance_insert BEFORE INSERT ON opening_balance WHEN (SELECT value FROM sys_config WHERE key='opened')='1' BEGIN SELECT RAISE(ABORT,'期初已开账，不可修改'); END;

CREATE TRIGGER lock_opening_balance_update BEFORE UPDATE ON opening_balance WHEN (SELECT value FROM sys_config WHERE key='opened')='1' BEGIN SELECT RAISE(ABORT,'期初已开账，不可修改'); END;

CREATE TRIGGER prevent_reopen BEFORE UPDATE OF value ON sys_config WHEN OLD.key='opened' AND OLD.value='1' AND NEW.value<>'1' BEGIN SELECT RAISE(ABORT,'不可重复或撤销开账'); END;