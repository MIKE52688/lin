DROP VIEW IF EXISTS receivable;
DROP VIEW IF EXISTS payable;
DROP VIEW IF EXISTS partner_ledger;
DROP VIEW IF EXISTS account_balance;
CREATE VIEW partner_ledger AS
 SELECT partner_id,obj_type side,amount_cent delta_cent,opening_date bill_date,'期初' bill_no,'opening_balance' bill_type,id bill_id FROM opening_balance WHERE obj_type IN ('receivable','payable') AND (SELECT value FROM sys_config WHERE key='opened')='1'
 UNION ALL SELECT partner_id,'receivable',total_amount_cent,bill_date,bill_no,'sales_bill',id FROM sales_bill WHERE status='posted'
 UNION ALL SELECT partner_id,'receivable',-total_amount_cent,bill_date,bill_no,'sales_return',id FROM sales_return WHERE status='posted'
 UNION ALL SELECT partner_id,'payable',total_amount_cent,bill_date,bill_no,'purchase_bill',id FROM purchase_bill WHERE status='posted'
 UNION ALL SELECT partner_id,'payable',-total_amount_cent,bill_date,bill_no,'purchase_return',id FROM purchase_return WHERE status='posted'
 UNION ALL SELECT partner_id,'payable',fee_amount_cent,bill_date,bill_no,'outsource_finish',id FROM outsource_finish WHERE status='posted'
 UNION ALL SELECT partner_id,CASE WHEN settlement_kind='normal' THEN 'receivable' ELSE 'payable' END,CASE WHEN settlement_kind='normal' THEN -total_amount_cent ELSE total_amount_cent END,bill_date,bill_no,'receipt',id FROM receipt WHERE status='posted'
 UNION ALL SELECT partner_id,CASE WHEN settlement_kind='normal' THEN 'payable' ELSE 'receivable' END,CASE WHEN settlement_kind='normal' THEN -total_amount_cent ELSE total_amount_cent END,bill_date,bill_no,'payment',id FROM payment WHERE status='posted';
CREATE VIEW receivable AS SELECT partner_id,SUM(delta_cent) balance_cent FROM partner_ledger WHERE side='receivable' GROUP BY partner_id;
CREATE VIEW payable AS SELECT partner_id,SUM(delta_cent) balance_cent FROM partner_ledger WHERE side='payable' GROUP BY partner_id;
CREATE VIEW account_balance AS SELECT id account_id,opening_balance_cent
 +COALESCE((SELECT SUM(total_amount_cent) FROM receipt WHERE account_id=a.id AND status='posted'),0)
 -COALESCE((SELECT SUM(total_amount_cent) FROM payment WHERE account_id=a.id AND status='posted'),0)
 +COALESCE((SELECT SUM(CASE WHEN direction='income' THEN total_amount_cent ELSE -total_amount_cent END) FROM income_expense WHERE account_id=a.id AND status='posted'),0) balance_cent FROM account a;
