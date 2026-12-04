# 《微软 ERP Dynamics AX 2009 企业开发指南》第 3 章（数据字典）表经验摘录

> **来源**：用户提供的扫描 PDF（书页 43–92，PDF 共 50 页），2026-12-03 提取。
> **版本提醒**：原书讲 AX 2009。EDT/字段组/索引/表方法/缓存/DeleteActions/Map/视图等概念在 D365FO 大体延续；ConfigurationKey、SecurityKey、虚拟公司/表集合、ISAM 临时表、Oracle 支持等属旧版机制——**遇到具体项目先核对 D365FO 现状，不直接照搬**。
> **隔离声明**：本文件是经验参考，不是规范；与 `d365fo-dev-standards` 冲突时以规范为准。
> 代码全文见 `code/` 对应文件，条目内只留要点。

## 1. 数据字典与同步（书页 43–45）
- **场景**：改表结构、DB 同步失败、怀疑有人直接改了数据库。
- **经验**：
  1. AX 数据字典**单向**同步到关系数据库：AOT 定义为准，直接在 DB 里加的字段/索引会在同步时被自动删除。
  2. 同步触发：导入许可证/改 Configuration Key、表创建/更新/删除、更改 EDT。
  3. 同步条件（表 3-1）：表需非 Temporary + ConfigurationKey 有效 + LicenseKey 有效；字段需 `SaveContents Yes` + 配置码有效；索引需 `Enable Yes` + 配置码有效。
  4. 同步失败只报整体失败时，用逐表同步 Job（`appl.dbSynchronize(i, false, true)` + `tableId2Name`）打印失败表名；极端情况：把表另起一名、AX 内同步成功后导入数据（导入必须含 RecId）——非常规做法慎用。
- **代码**：`code/xpp-book-syn-table.xpp`
- **与规范的关系**：不冲突；对 TDD"风险"节里 DBSync 影响评估有参考价值。

## 2. 表的创建与命名惯例（书页 45–48）
- **场景**：新建业务表、读标准表结构。
- **经验**：
  1. 应用程序表在 AOT→Data Dictionary→Tables（标准包约 2700 张）；系统表在 System Documentation→Tables（约 42 张，结构不可改）。
  2. **建字段最常用做法：把 EDT 拖到表的 Fields 节点**——字段名自动继承 EDT 名；书明确"最佳实践建议所有表的字段都扩展自 EDT 或枚举类型"（与规范"所有字段必须用 EDT"一致）。
  3. 命名惯例：主数据表以 `Table` 结尾（CustTable/VendTable），主从关系的主表以 `Table` 结尾、从表以 `Line` 结尾（SalesTable/SalesLine）。
  4. 表浏览器（SysTableBrowser）看数据方便，但**在其中编辑/新增数据会跳过主窗体业务逻辑**，可能破坏数据完整性——只用来看，别用来改。
- **与规范的关系**：与表模板/EDT 规则一致；命名惯例属 AX 传统，D365FO 前缀规范优先。

## 3. 表属性要点（书页 47–48）
- **场景**：核对新表属性、排查"字段没同步/没有 DataAreaId/查不动"等问题。
- **经验**：
  - `SaveDataPerCompany Yes` → 系统自动加 `DataAreaId` 字段并作为索引第一字段；与 System* 表（如 SysUserInfo）无关的表设 No。
  - `CreateRecIdIndex Yes` → 把 RecId 设为索引；通过 RecId 查找的表（SalesTable/SalesLine）需要 Yes。
  - `PrimaryIndex` **必须是唯一索引**；`ClusteredIndex` 可不唯一。
  - `TableGroup`：Miscellaneous/Parameter/Group/Main/Transaction/WorksheetHeader/WorksheetLine；既影响筛选/查询优化（forceliterals），也决定 `SysDatabaseTransDelete` 认为哪些是"交易数据"（Transaction + 两个 Worksheet 组）。
  - `TitleField1/2`：窗体标题显示的两个关键字段；`FormRef`/`ReportRef`：Go to main table / 打印报表入口菜单项。
  - `CreatedBy/CreatedDate/CreatedTime/Modified*` 由属性开关控制，系统字段自动产生（见第 5 节）。
- **与规范的关系**：不冲突；新建表属性核对清单可对照。

## 4. 表缓存（书页 48–51）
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

## 5. 表变量语义（书页 51–52、83–86）
- **场景**：复制记录、传参给方法、临时表共享数据。
- **经验**：
  1. **表变量是引用**：`t2 = t1` 让两者指向同一行记录；改一个另一个跟着变。
  2. 要独立副本：`t2.data(t1)`（复制含系统字段 DataAreaId/RecId/CreatedBy 的所有字段）或 `buf2buf(t1, t2)`（只复制非系统字段，RecId 等不复制）。
  3. `data()` 只作用于**当前一行**，不复制整个数据区；循环复制临时表要逐行 `data()` + `insert()`。
  4. **临时表传参是"传址"**：传入的表变量与实参指向同一数据区；`setTmpData()`（或直接赋值）让多个临时表变量共享一块数据区；变量置 `null` 或再无指针指向时数据区自动释放。
  5. 非 forupdate 查询出来的记录改字段值不会写库。
- **代码**：`code/xpp-book-buffer-semantics.xpp`
- **与规范的关系**：不冲突；属于 X++ 语言级语义，写类逻辑时必知。

## 6. 字段、字段组、系统字段（书页 52–56）
- **场景**：建字段/字段组、下拉列表与自动报表字段来源。
- **经验**：
  1. 新建字段四法：Fields 节点新建（选类型）/ **拖 EDT 或枚举**（最常用、最佳实践）/ 从别表拖字段（继承属性）/ 右键"重复"（批量同属性字段）。
  2. 字段重点属性：`Mandatory`、`AllowEditOnCreate`、`AllowEdit`、`Visible`、`AliasFor`（别名搜索，如 InventTable.ItemId 的 NameAlias）、`ExtendedDataType`、`StringSize`（继承 EDT 时自动取 EDT 长度）、`Adjustment`、`EnumType`、`FieldUpdate`、`SaveContents`（No 时 DB 有字段但不保存数据）。
  3. **系统字段产生条件**（表 3-5）：RecId/recVersion 总是产生；DataAreaId 当 SaveDataPerCompany=Yes；Created*/Modified* 各由对应属性开关控制。
  4. **字段组**：一个字段可属多组；系统内置 AutoReport（打印/自动报表字段）与 AutoLookup（下拉列表字段，为空时退化为 TitleField1/2 + 各索引首字段）；推荐新建 `Overview`（常用字段）与 `Identification`（唯一键/关键字段）两组。
  5. 窗体/报表引用字段组后，组增删字段会自动反映，无需逐控件改；但**方法加入字段组后，删除方法要手工检查字段组**。
  6. 元素名最长 **30 字符**；数据库里索引名以 `I_<表编号>` 前缀；超长会截断+编号，用 `dictTable.name(DbBackend::Sql)` 可查数据库真实表名（SqlDictionary 表记录 name↔sqlName 映射）。
- **与规范的关系**：与表模板"5 个 Auto 字段组"、EDT 规则一致；AliasFor/字段组细节为补充。

## 7. RecId / recVersion（书页 56–58）
- **场景**：理解主键与并发、外部程序写库。
- **经验**：
  1. RecId 是 64 位（Int64）系统字段，每表至少一个唯一索引；若无唯一索引，系统会把"字段最少的索引 + RecId"组成唯一索引。
  2. AX 4.0 起 RecId **表内唯一**（与 DataAreaId 无关）：不同公司可有相同 RecId，同表内（即使跨公司）不可重复。
  3. AOS 一次性从 DB 分配 250 个 RecId 缓存（SystemSequences 表 SEQUO 记录 nextVal/tabId）；RecId 不保证连续、不代表插入先后（回滚/停 AOS 会丢弃预分配；多 AOS 更不能保证顺序）；AX2009 起始值 5637144576，上限 9223372036854775807。
  4. 外部程序/升级批量产生数据时用 `SystemSequence::suspendRecIds/removeRecIdSuspension/reserveValues` 预留 RecId 段。
  5. `recVersion` 32 位，新增为 1，修改赋随机值——乐观并发（OCC）用它判断记录是否被别的连接改过。
- **与规范的关系**：不冲突；理解性知识。

## 8. 公司账户与跨公司（书页 58–65）
- **场景**：多公司数据、跨公司查询/切换公司写代码。
- **经验**：
  1. `changeCompany("CEE") { ... }` 切换公司；**切换后必须把表变量置 null 清空缓存**，否则查到的还是旧公司数据。
  2. `crossCompany` 查所有公司；`crossCompany:c` + 容器 `['CEE','CEU']` 查指定公司列表；数据表太大不宜用全公司查询。
  3. 虚拟公司（表集合 Table Collections）：共享表的数据存于虚拟公司 DataAreaId；**共享某表时，该表外键指向的相关表也必须一起共享**（共享 InventTable 必须连 InventItemGroup），反向不必（共享 InventItemGroup 可不共享 InventTable）。查询用真实公司账号，不能用虚拟公司账号。
  4. `SaveDataPerCompany` 在**已有数据**的表上切换会出事：Yes→No 删除 DataAreaId 可能导致唯一索引冲突（不同公司同账号），同步失败；No→Yes 后所有 DataAreaId 被赋默认公司 Dat。
  5. 公司账户编码 4 字符，避免数据库/AX 关键字（?、;、! 等）；`DAT` 是系统必需默认账户。
- **代码**：`code/xpp-book-company.xpp`
- **与规范的关系**：不冲突；D365FO 跨公司共享机制可能已变化，使用前核对。

## 9. 索引（书页 66–68）
- **场景**：建索引、性能权衡。
- **经验**：
  1. 索引提升查询但拖慢 Update/Insert/Delete（每次写都要更新索引），**建议单表不超过 10 个索引**；聚簇索引每表只能一个。
  2. `AllowDuplicates No` = 唯一索引；`PrimaryIndex` 只能是唯一索引；未设 ClusteredIndex 时主索引默认作聚簇。
  3. **主索引**（完整性/唯一性）：唯一、尽可能短、不可变更；**聚簇索引**（性能）：选最常用作查询条件的值（InventTable 的 ItemIdx / CustTable 的 AccountNum），值可重复。
  4. `SaveDataPerCompany Yes` 的表，系统自动把 `DataAreaId` 加到索引第一字段。
  5. 数据库索引被重命名为 `I_<表编号><索引名>`；创建后记得保存并同步。
- **与规范的关系**：与"网格/查询用字段必须有索引支撑"一致；这是选型细节补充。

## 10. 表方法（书页 69–75）——与用户口述经验互相印证
- **场景**：覆盖系统表方法、写复用逻辑。
- **经验**：
  1. 覆盖系统方法**必须 `super()`**（否则父类逻辑失效）；所有表实例的系统方法继承自 xRecord。
  2. `find()` 静态方法：书里的 InventTable 版本带 `index hint ItemIdx`；`exist()` 版本是 `return itemId && (select RecId from inventTable index hint ItemIdx where ...).RecId != 0;`。书称"应为所有表实现 find/exist，是 AX 标准范式要求，但非强制"——与用户样板一致（用户 exist 用 `index hint PurchIdx`）。
  3. `initValue()`：窗体新建行自动调用；**纯代码新建记录时不会自动调用，必须显式调用**——流水号/单据编号/默认值放这里要特别注意调用路径。
  4. `validateField(fieldId)`：字段值改变并失去焦点时触发；先 `super()`（外键/必填合法性由父类校验），再针对 `fieldNum(表,字段)` 判断，失败用 `checkFailed()`。
  5. `modifiedField(fieldId)`：**validateField 返回 true 才触发**；用于基于该字段的联动赋值（改客户账号→同步发票账号）。这条解释了用户经验里"变化后动手 vs 变化后把关"的先后顺序。
  6. `validateWrite()`：保存前触发，返回 false 阻止保存，true 才继续 insert/update；跨字段一致性校验放这里（示例：发票账户币种 == 本表币种）。
  7. `insert()/update()`：如覆盖，代码放 `super()` 前/后语义不同（super 前尚未落库）；书建议把同步数据的代码挪到这两个方法里。
  8. **`write()` 系统永不自动触发**（只能代码显式调），弊大于利——"最好忘记它的存在"，校验/同步别放这里。
  9. `validateDelete()/delete()`：删除前校验（`checkFailed` 阻止），`delete()` 里 super 前后分别表示"尚未删/已删"。
  10. `orig()`：取最后一次提交到 DB 的记录值，用于对比修改前后（如 modifiedField 里打印旧值/新值）。
  11. `aosValidateDelete/Insert/Read/Update`：AOS 层验证，由 insert/update 的 super 调用，返回 false 抛 Exception::Error。
- **代码**：`code/xpp-book-table-methods.xpp`
- **与规范的关系**：不冲突，且**印证了用户口述的"代码放对方法"经验**（职责映射一致）；补充了 super()、触发顺序、initValue 代码路径三个坑。

## 11. 关联与删除触发事件（书页 75–80）
- **场景**：主从表、通用外键、级联删除。
- **经验**：
  1. 主从关联在**外键表（子表）**的 Relations 节点建：字段+RelatedField 指向主表；表关系会覆盖 EDT 上定义的关系规则。
  2. 关系类型除"标准"外还有"固定字段""固定的相关字段"（给关系附加常量条件，如 InventTrans.TransType == 3）；多态关联（Polymorphic Associations，如 PriceDiscTable）让同一字段按枚举值映射到不同主表。
  3. 通用关联（Generic Record Reference）：`RefRecId` 关联指定表任意记录；`RefRecId + RefTableID` 关联指定若干表（Address 表）；`RefRecId + Common` 关联任意表的任意记录。
  4. **DeleteActions**：定义在主表，子表要删的记录写在 DeleteActions 节点；**前提是子表建立了到主表的 Relations**，没有关系则 Cascade 对子表无影响。
  5. 四种删除类型：`None`（不触发）/ `Cascade`（删子表相关记录）/ `Restricted`（有子表记录则报错禁止删）/ `Cascade+Restricted`（窗体/表浏览器删除按 Restricted 阻止，X++ 代码删除按 Cascade 全删；多层主从会连带下级）——书中注明"过于晦涩，实际很少用"。
- **与规范的关系**：不冲突；规范"显式 Relations + OnDelete"与 Cascade/Restricted 语义对应。

## 12. 临时表（书页 80–87）
- **场景**：批处理中间数据、报表临时结果。
- **经验**：
  1. 三种产生方式：设计时 `Temporary Yes`（约定命名 `tmp*` 前缀）、配置码未启用（表不同步到 DB，代码不报编译错）、运行时 `setTmp()` 把正常表当临时表用。
  2. **警告**：`setTmp()` 把真实表当临时表易让其他程序员误解、后果严重——尽量少用/不用，宁可复制一个结构相同的临时表；`isTmp()` 可判断。
  3. 临时表数据存 AOS/客户端内存，超约 128KB（实测 InventTable 约 87 行）写磁盘 ISAM 文件，性能骤降；集合 DML 语句会降级为逐行处理；**临时表的索引依然重要**（ISAM 文件同时含数据和索引）。
  4. 插入用 `doInsert()` 而非 `insert()` 可避免触发表的 Insert 方法；临时表不写数据库、DeleteActions 永不触发、数据库日志/预警无效、**TTSBegin/TTSCommit/TTSAbort 对临时表无效**（要用表变量自身的 `ttsbegin()/ttsabort()`）。
  5. 临时表作为参数传递是传指针（见第 5 节）；`setTmpData()` 共享数据区。
- **代码**：`code/xpp-book-temporary.xpp`
- **与规范的关系**：不冲突；D365FO 临时表（TempDB/InMemory）机制已有演进，具体属性先核对。

## 13. Map / 视图（书页 88–92）
- **场景**：多模块相似逻辑复用、只读聚合视图。
- **经验**：
  1. **表映射 Map**：把不同表的字段映射到公共 Map 字段（MapFieldTo 可映射到不同名的真实字段），通用方法写在 Map 的 Methods 上，调用 `表.Map名::方法()`——避免几十个模块各写一份地址/币种处理（标准包 AddressMap 是范例）。Map 与类 Maps 完全无关。
  2. **视图**：由查询定义的虚拟表，同步成数据库视图（预编译、性能好，只返回定义字段）；AX 视图只读；可作为窗体/报表数据源、X++ 查询方式同真实表。
  3. 视图四节点：Metadata（Data Sources 或 Query 二选一，不可同时）、Fields（可含 SUM/MIN/MAX/AVG/COUNT 聚合，Aggregation 属性指定）、Field Groups、Methods（display/edit 方法，只能引用视图返回字段）。
  4. 用了聚合函数后其他字段自动 Group by（VendSummary 例子：供应商 + 交易金额 Sum）。
- **与规范的关系**：视图部分与 `query-templates/` 视图可读/字段组规则一致；Map 是规范未覆盖的补充知识。
