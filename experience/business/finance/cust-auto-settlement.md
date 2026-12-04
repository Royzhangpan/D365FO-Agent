# 财务业务经验

## 客户未结交易自动结算（CustVendOpenTransManager 模式）
- **场景**：用代码结算客户未结交易——给定一笔未结记录（如一张发票或一笔收款），自动找对手方逐笔核销直到金额清零。典型用途：收款自动核销、接口/批量导入后的自动对账核销。
- **前提/边界**：
  - 入参是 `CustTransOpen.RecId`（未结交易），不是 `CustTrans.RecId`——结算以未结视图（open）为准
  - 方向由金额符号自动决定：from 为发票（>0）找付款（<0），from 为付款（<0）找发票（>0）
  - 结算过账日期可指定（`SettleDatePrinc::SelectDate`），日期范围可选参数（默认全范围）
- **经验**（要点）：
  1. **`CustVendOpenTransManager` 是标准结算引擎**：`CustVendOpenTransManager::construct(custTable)`——同一套 API 客户/供应商通用（命名里的 CustVend 即此意），供应商结算把 CustTable/CustTransOpen 换成 VendTable/VendTransOpen 即可。
  2. **候选过滤四条件**：同客户 + 金额符号与 from 相反 + TransDate 在范围内 + join `CustTrans` 校验 `PostingProfile` 一致（过账模板不同不结算）；`order by TransDate Asc` 先核销最早交易。
  3. **防重复标记**：`notexists join SpecTrans`（`RefCompany + RefTableId + RefRecId` 匹配）——SpecTrans 里已有记录说明该未结交易已被其他结算标记/占用，跳过。
  4. **循环内重读剩余金额**：每轮先 `CustTransOpen::find(_custTransOpenRecId)` 重读，`AmountCur == 0` 则 break——结算会实时扣减 open 金额，**不能在循环外缓存**。
  5. **标记与提交**：`updateTransMarked(from, true)` + `updateTransMarked(to, true)` 双标记 → `parmSettlePostingType(SettleDatePrinc::SelectDate)` + `parmSettlePostingDate(_settleDate)` → `settleMarkedTrans()` 执行；整个循环包在 `ttsbegin/ttscommit`。
- **代码**：`code/cust-auto-settlement.xpp`
- **来源**：用户口述，2026-12-04
- **与规范的关系**：不冲突；`CustVendOpenTransManager` API 在 D365FO 中仍在。
