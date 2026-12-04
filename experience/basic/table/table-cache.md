# 表缓存经验

> **来源**：《微软 ERP Dynamics AX 2009 企业开发指南》第 3 章书摘（书页 48–51；2026-12-04 按表侧面拆分）。
> **隔离声明**：经验参考非规范；与 `d365fo-dev-standards` 冲突以规范为准。代码全文见 `code/xpp-book-cache.xpp`。

## 表缓存（书页 48–51）
- **场景**：性能调优、查"为什么改了数据代码读到的还是旧值"。
- **经验**：
  1. `CacheLookup` 取值：None / Found / NotInTTS / FoundAndEmpty / EntireTable；**频繁更新的表不设缓存**（InventTrans/LedgerTrans 等均无缓存）。
  2. 记录缓存生效需**同时满足 4 条件**：缓存模式为 Found/NotInTTS/FoundAndEmpty 之一；where 全部用等号 `==`；where 字段有对应唯一索引（最好匹配 PrimaryIndex）；单表查询无 join。范围查询（>=）或无 where 都直接查库。
  3. 优化案例：把 `ItemId + DimGroupId` 双条件改成只按唯一索引 `ItemIdx` 查，才命中缓存；`forupdate` 强制查库并刷新缓存（同一事务第一次 forupdate 后，后续普通 select 走缓存）。
  4. Found/FoundAndEmpty 事务不敏感，NotInTTS 在事务内第一次查询必走 DB；FoundAndEmpty 连"查不到"也缓存；`disableCache()` 阻止使用缓存。
  5. **整表缓存 EntireTable**：首次查询全表读入 AOS，按公司分开缓存；适合参数配置等小而频繁读的表；任何更新/插入/删除会清空整表缓存，且 24 小时后自动清空——大表/频繁更新表禁用；`SysFlushData::doFlush()` 可代码清缓存。
  6. 系统表缓存模式默认 Found 且不可改。
- **代码**：`code/xpp-book-cache.xpp`
- **与规范的关系**：不冲突；性能类经验，涉及具体表属性时以项目实际为准。
