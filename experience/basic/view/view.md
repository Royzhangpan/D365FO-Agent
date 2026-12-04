# 视图 View 经验

> **来源**：《微软 ERP Dynamics AX 2009 企业开发指南》第 3 章书摘（书页 90–92；2026-12-04 拆分为独立 AOT 类别）。
> **隔离声明**：经验参考非规范；与 `d365fo-dev-standards` 冲突以规范为准。

## 视图（书页 90–92）
- **场景**：只读聚合查询、报表数据源。
- **经验**：
  1. **视图**：由查询定义的虚拟表，同步成数据库视图（预编译、性能好，只返回定义字段）；AX 视图只读；可作为窗体/报表数据源，X++ 查询方式同真实表。
  2. 视图四节点：Metadata（Data Sources 或 Query 二选一，不可同时）、Fields（可含 SUM/MIN/MAX/AVG/COUNT 聚合，Aggregation 属性指定）、Field Groups、Methods（display/edit 方法，只能引用视图返回字段）。
  3. 用了聚合函数后其他字段自动 Group by（VendSummary 例子：供应商 + 交易金额 Sum）。
- **与规范的关系**：与 `query-templates/` 视图可读/字段组规则一致。
