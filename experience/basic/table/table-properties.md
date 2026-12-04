# 表属性经验（创建 / 命名 / 属性 / 同步）

> **来源**：《微软 ERP Dynamics AX 2009 企业开发指南》第 3 章书摘（2026-12-03 从扫描 PDF 提取，2026-12-04 按表侧面拆分）。
> **版本提醒**：原书 AX 2009——ConfigurationKey/SecurityKey/虚拟公司等旧机制遇 D365FO 先核对现状，不直接照搬。
> **隔离声明**：经验参考非规范；与 `d365fo-dev-standards` 冲突以规范为准。代码全文见 `code/xpp-book-syn-table.xpp`。

## 数据字典与同步（书页 43–45）
- **场景**：改表结构、DB 同步失败、怀疑有人直接改了数据库。
- **经验**：
  1. AX 数据字典**单向**同步到关系数据库：AOT 定义为准，直接在 DB 里加的字段/索引会在同步时被自动删除。
  2. 同步触发：导入许可证/改 Configuration Key、表创建/更新/删除、更改 EDT。
  3. 同步条件（表 3-1）：表需非 Temporary + ConfigurationKey 有效 + LicenseKey 有效；字段需 `SaveContents Yes` + 配置码有效；索引需 `Enable Yes` + 配置码有效。
  4. 同步失败只报整体失败时，用逐表同步 Job（`appl.dbSynchronize(i, false, true)` + `tableId2Name`）打印失败表名；极端情况：把表另起一名、AX 内同步成功后导入数据（导入必须含 RecId）——非常规做法慎用。
- **代码**：`code/xpp-book-syn-table.xpp`
- **与规范的关系**：不冲突；对 TDD"风险"节里 DBSync 影响评估有参考价值。

## 表的创建与命名惯例（书页 45–48）
- **场景**：新建业务表、读标准表结构。
- **经验**：
  1. 应用程序表在 AOT→Data Dictionary→Tables（标准包约 2700 张）；系统表在 System Documentation→Tables（约 42 张，结构不可改）。
  2. **建字段最常用做法：把 EDT 拖到表的 Fields 节点**——字段名自动继承 EDT 名；书明确"最佳实践建议所有表的字段都扩展自 EDT 或枚举类型"（与规范"所有字段必须用 EDT"一致）。
  3. 命名惯例：主数据表以 `Table` 结尾（CustTable/VendTable），主从关系的主表以 `Table` 结尾、从表以 `Line` 结尾（SalesTable/SalesLine）。
  4. 表浏览器（SysTableBrowser）看数据方便，但**在其中编辑/新增数据会跳过主窗体业务逻辑**，可能破坏数据完整性——只用来看，别用来改。
- **与规范的关系**：与表模板/EDT 规则一致；命名惯例属 AX 传统，D365FO 前缀规范优先。

## 表属性要点（书页 47–48）
- **场景**：核对新表属性、排查"字段没同步/没有 DataAreaId/查不动"等问题。
- **经验**：
  - `SaveDataPerCompany Yes` → 系统自动加 `DataAreaId` 字段并作为索引第一字段；与 System* 表（如 SysUserInfo）无关的表设 No。
  - `CreateRecIdIndex Yes` → 把 RecId 设为索引；通过 RecId 查找的表（SalesTable/SalesLine）需要 Yes。
  - `PrimaryIndex` **必须是唯一索引**；`ClusteredIndex` 可不唯一。
  - `TableGroup`：Miscellaneous/Parameter/Group/Main/Transaction/WorksheetHeader/WorksheetLine；既影响筛选/查询优化（forceliterals），也决定 `SysDatabaseTransDelete` 认为哪些是"交易数据"（Transaction + 两个 Worksheet 组）。
  - `TitleField1/2`：窗体标题显示的两个关键字段；`FormRef`/`ReportRef`：Go to main table / 打印报表入口菜单项。
  - `CreatedBy/CreatedDate/CreatedTime/Modified*` 由属性开关控制，系统字段自动产生（见 `table-fields.md` 系统字段产生条件）。
- **与规范的关系**：不冲突；新建表属性核对清单可对照。
