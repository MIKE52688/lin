# M1 数据结构与业务口径

物理表数量仍为74。M0逐字段字典保留在 `data-dictionary.md`；本页补充所有M1变化。

|表|新增字段|说明|
|---|---|---|
|purchase_item|source_item_id INTEGER FK→purchase_order_item|来源订单行，可空（独立进货）；带来源时必须匹配源头、商品和可执行数量|
|sales_item|source_item_id INTEGER FK→sales_order_item|来源销售订单行，可空（独立销售）|
|purchase_return_item|source_item_id INTEGER FK→purchase_item|来源进货行；应用要求必填，限制累计退货数量及退货金额|
|sales_return_item|source_item_id INTEGER FK→sales_item|来源销售行；应用要求必填，限制累计退货并恢复该原行实际出库成本|
|purchase_item/sales_item/purchase_return_item/sales_return_item/transfer_item/adjust_item/other_item|cost_cent INTEGER NOT NULL DEFAULT 0 CHECK>=0|实际库存成本总额（分）。销售金额与出库成本分开；调拨一出一入成本完全一致；报损/其他出库按当前库存平均成本|
|receipt/payment|settlement_kind TEXT NOT NULL DEFAULT normal|normal正常收付款；refund退货退款，数据库约束仅允许二者|
|sys_config|schema_version=1|M1迁移标记，只执行一次；不改变原开账状态|
|sys_config|last_post_date|最近过账日期，禁止倒序过账，防止历史库存成本被静默重算|
|sys_config|m1_demo_complete=1|仅演示库标记，防止重复灌入同一流程|
|permission|trade / reports|新增贸易单据、基础报表菜单；既有管理员自动获权，普通用户需授权|

## 唯一余额口径

`partner_ledger`统一汇集已开账期初、已过账进货/销售、退货、收付款。应收/应付视图按单位汇总此流水。**不再用主单已收/已付字段扣减余额**，避免核销明细和已收字段双扣。

|事件|应收变化|应付变化|资金变化|
|---|---|---|---|
|销售|+金额|0|0|
|销售退货|-金额|0|0|
|正常收款|-金额|0|+金额|
|客户退款（付款refund）|+金额|0|-金额|
|进货|0|+金额|0|
|进货退货|0|-金额|0|
|正常付款|0|-金额|-金额|
|供应商退款（收款refund）|0|+金额|+金额|
|收入/费用|0|0|+/-金额|

正常收付只能核销正余额，退货退款只能核销退货形成的负余额。每个核销目标的剩余数为原单或期初金额减退货、减正常核销、加退款核销；同一往来单位、同一方向，支持部分及多单分配，无未分配余款。`received_cent/paid_cent`只同步显示净实收/净实付。`allocated_cent`在过账时等于单据总额。

`account_balance`=账户已开账期初+已过账收款-已过账付款+其他收入-费用；不覆盖`account.opening_balance_cent`，保留其期初语义。

## 数量、成本与来源

- 数量输入先以Decimal校验，最多4位小数；SQLite沿用REAL字段，运算时转换回Decimal；金额为整数分，ROUND_HALF_UP。
- 出库成本按库存总成本×出库数量/库存数量分摊，出清时扣完全部尾差。不会按已经舍入的显示均价乘数量。
- 来源订单的金额、退货的金额和销售退货成本按原行累计数量比例分摊，最后一次结清尾差；多个草稿可竞争剩余量，最终在写事务中过账复核。
- 退货不重开原订单的执行数量，订单执行量是累计发货/收货毛量；重新补发应另下订单或新建独立业务单。
- 进货退货金额沿用原进货价格，但库存扣减按当前均价；金额与成本差异可在行记录中追溯，尚无完整会计损益归集。
- 单据、库存、来源执行量、核销和审计共同提交或回滚。过账成功后不可直接修改/删除，尚无完整冲红。

## 报表

当前库存不做日期回溯。销售净额含区间退货和原出库成本冲回；应收应付按截至结束日期汇总；对账单区间期初取开始日前累计余额，区间内按日期和实际过账审计序号排列，显示逐笔余额。双重往来单位按应收/应付方向分别核对。
