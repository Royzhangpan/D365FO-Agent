# 跨公司经验（changeCompany / crossCompany / 虚拟公司）

> **来源**：《微软 ERP Dynamics AX 2009 企业开发指南》第 3 章书摘（书页 58–65；2026-12-04 拆分归入 common——跨公司是跨表/跨类别的运行时上下文经验）。
> **版本提醒**：D365FO 跨公司数据共享机制可能有变化，使用前核对。
> **隔离声明**：经验参考非规范；与 `d365fo-dev-standards` 冲突以规范为准。代码全文见 `code/xpp-book-company.xpp`。

## 公司账户与跨公司（书页 58–65）
- **场景**：多公司数据、跨公司查询/切换公司写代码。
- **经验**：
  1. `changeCompany("CEE") { ... }` 切换公司；**切换后必须把表变量置 null 清空缓存**，否则查到的还是旧公司数据。
  2. `crossCompany` 查所有公司；`crossCompany:c` + 容器 `['CEE','CEU']` 查指定公司列表；数据表太大不宜用全公司查询。
  3. 虚拟公司（表集合 Table Collections）：共享表的数据存于虚拟公司 DataAreaId；**共享某表时，该表外键指向的相关表也必须一起共享**（共享 InventTable 必须连 InventItemGroup），反向不必（共享 InventItemGroup 可不共享 InventTable）。查询用真实公司账号，不能用虚拟公司账号。
  4. `SaveDataPerCompany` 在**已有数据**的表上切换会出事：Yes→No 删除 DataAreaId 可能导致唯一索引冲突（不同公司同账号），同步失败；No→Yes 后所有 DataAreaId 被赋默认公司 Dat。
  5. 公司账户编码 4 字符，避免数据库/AX 关键字（?、;、! 等）；`DAT` 是系统必需默认账户。
- **代码**：`code/xpp-book-company.xpp`
- **与规范的关系**：不冲突；D365FO 跨公司共享机制可能已变化，使用前核对。
