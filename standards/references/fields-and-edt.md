# 表字段创建规则与 EDT 选择

## 硬性规则
1. **所有表字段必须使用 EDT**（枚举字段用 `EnumType`，容器字段除外）。禁止裸 `StringSize`/裸 Int 等无 EDT 字段。
2. 代码中的变量同样 EDT 优先于基本类型（FTECH03 规范）。

## 新增字段前的必问项（需求澄清阶段，写在方案里向用户确认）
**该字段是否来源于其他表？** 判断标准：该业务概念在系统中已有主表承载（如销售订单号 → `SalesTable.SalesId`，仓库 → `InventTable.InventSiteId`，客户账号 → `CustTable.AccountNum`）。

- 有来源表 → **直接复用来源表对应字段所用的标准 EDT**（如 `SalesId`），不新建、不另选。
  - 保持 EDT 原有语义（长度、格式校验、References 关系）。
  - `Label` 可按当前表语境覆盖（遵循标签规范），其余属性不动。
- 无来源表 → 先搜标准 EDT（按语义搜索，不按名称碰运气）：
  - 金额 → `Amount`/`AmountCur`/`AmountMST`；数量 → `Qty`；货币 → `CurrencyCode`；汇率 → `ExchRate`
  - 名称/描述 → `Name`/`Description`；日期 → `TransDate`/`StartDate`；凭证 → `Voucher`；RecId 引用 → `RefRecId`
  - 维度值 → `DimensionValue`；法人 → `CompanyId`；分组标识 → `<业务>Id` 类标准 EDT（如 `CustGroupId`）
- 标准库确实没有语义匹配的 EDT → 才新建 EDT。

## 新建 EDT 的规则
1. 命名带前缀（`HSO<Xxx>`）；**Extends 继承为可选项（2026-12-03 规则调整，不再强制）**——有语义匹配的标准 EDT 可继承以复用其格式/校验（如单据号继承 `DocumentId`）；没有匹配的就直接从基础类型起步（`StringSize`/Int 按业务设置）。
2. 必须有 `Label` + `HelpText`，且两者内容不同；核对翻译。
3. 该 EDT 用于某表主键字段时，其 `References` 节点必须指向该表（FTECH03 强制）。
4. 长度按业务上限设置，宁短勿长但留余量；不用空配置键。

## 关系与档位覆盖项
- EDT 自带 Table References 会生成隐式字段关系；**HSO 档位覆盖项（公司级惯例）：字段上写 `IgnoreEDTRelation Yes`，改用表级显式 `Relations`（`AxTableRelation` + `OnDelete`），更可控**。无项目特别说明时默认遵循此公司惯例。
- 复用来源表的 EDT 时，关系指向仍是来源主表——若当前表需要指向别的表，用显式 Relations 表达。

## 禁止事项
- 复用语义不符的标准 EDT（如用 `Name` 存编号、用 `Description` 存金额）。
- 字段与 EDT 语义割裂后另起 Label 掩盖语义偏差。
- 跳过"来源表确认"直接新建 EDT。
