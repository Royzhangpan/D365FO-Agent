# 表字段经验（字段 / 字段组 / 系统字段 / RecId）

> **来源**：《微软 ERP Dynamics AX 2009 企业开发指南》第 3 章书摘（2026-12-03 提取，2026-12-04 按表侧面拆分）。
> **版本提醒**：原书 AX 2009——ConfigurationKey/SecurityKey 等旧机制遇 D365FO 先核对现状。
> **隔离声明**：经验参考非规范；与 `d365fo-dev-standards` 冲突以规范为准。

## 字段、字段组、系统字段（书页 52–56）
- **场景**：建字段/字段组、下拉列表与自动报表字段来源。
- **经验**：
  1. 新建字段四法：Fields 节点新建（选类型）/ **拖 EDT 或枚举**（最常用、最佳实践）/ 从别表拖字段（继承属性）/ 右键"重复"（批量同属性字段）。
  2. 字段重点属性：`Mandatory`、`AllowEditOnCreate`、`AllowEdit`、`Visible`、`AliasFor`（别名搜索，如 InventTable.ItemId 的 NameAlias）、`ExtendedDataType`、`StringSize`（继承 EDT 时自动取 EDT 长度）、`Adjustment`、`EnumType`、`FieldUpdate`、`SaveContents`（No 时 DB 有字段但不保存数据）。
  3. **系统字段产生条件**（表 3-5）：RecId/recVersion 总是产生；DataAreaId 当 SaveDataPerCompany=Yes；Created*/Modified* 各由对应属性开关控制。
  4. **字段组**：一个字段可属多组；系统内置 AutoReport（打印/自动报表字段）与 AutoLookup（下拉列表字段，为空时退化为 TitleField1/2 + 各索引首字段）；推荐新建 `Overview`（常用字段）与 `Identification`（唯一键/关键字段）两组。
  5. 窗体/报表引用字段组后，组增删字段会自动反映，无需逐控件改；但**方法加入字段组后，删除方法要手工检查字段组**。
  6. 元素名最长 **30 字符**；数据库里索引名以 `I_<表编号>` 前缀；超长会截断+编号，用 `dictTable.name(DbBackend::Sql)` 可查数据库真实表名（SqlDictionary 表记录 name↔sqlName 映射）。
- **与规范的关系**：与表模板"5 个 Auto 字段组"、EDT 规则一致；AliasFor/字段组细节为补充。

## RecId / recVersion（书页 56–58）
- **场景**：理解主键与并发、外部程序写库。
- **经验**：
  1. RecId 是 64 位（Int64）系统字段，每表至少一个唯一索引；若无唯一索引，系统会把"字段最少的索引 + RecId"组成唯一索引。
  2. AX 4.0 起 RecId **表内唯一**（与 DataAreaId 无关）：不同公司可有相同 RecId，同表内（即使跨公司）不可重复。
  3. AOS 一次性从 DB 分配 250 个 RecId 缓存（SystemSequences 表 SEQUO 记录 nextVal/tabId）；RecId 不保证连续、不代表插入先后（回滚/停 AOS 会丢弃预分配；多 AOS 更不能保证顺序）；AX2009 起始值 5637144576，上限 9223372036854775807。
  4. 外部程序/升级批量产生数据时用 `SystemSequence::suspendRecIds/removeRecIdSuspension/reserveValues` 预留 RecId 段。
  5. `recVersion` 32 位，新增为 1，修改赋随机值——乐观并发（OCC）用它判断记录是否被别的连接改过。
- **与规范的关系**：不冲突；理解性知识。
