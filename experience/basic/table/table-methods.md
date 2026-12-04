# 常用表方法经验

> 代码全文在 `code/` 子目录（按条目一文件），条目内只留要点——需要写代码时才读对应文件。

## find 方法标准写法
- **场景**：任何需要按唯一键取单条记录的表方法（新建表交付时几乎必写）。
- **代码**：`code/table-find.xpp`
- **要点**：
  1. `selectForUpdate(_update)` 独立前置——`_update=true` 才锁记录供编辑，默认只读
  2. `if (_itemId)` 空值短路——键为空不发查询，直接返回空缓冲，调用方用 `if (inventTable)` 判断
  3. `firstonly` 必须——按唯一键查询也显式声明，避免退化扫描
  4. 返回缓冲而非 boolean——存在性判断交给调用方；需要 boolean 时另写 `exist`
  5. 参数惯例：`_键名, boolean _update = false` 顺序与默认值全库统一
- **来源**：用户口述，2026-12-03
- **与规范的关系**：与 `assets/table-templates/`（表模板内置 find/exists 骨架）方向一致，此处是代码级实现细节的展开参考。

## exist 方法标准写法
- **场景**：只判断存在性、不需要记录内容的场合（校验、重复检查、前置条件判断）；与 find 成对出现。
- **代码**：`code/table-exist.xpp`
- **要点**：
  1. `select firstonly RecId from purchTable` 只取 RecId 不捞整行——纯存在性判断的最小 IO 形态（对照 find：要返回缓冲所以查整个缓冲）
  2. `index hint PurchIdx` 显式走唯一索引，不靠优化器猜
  3. `(select ...).RecId != 0` 内联探针，一行 return，不引入中间变量
  4. 返回 boolean、无 `_update` 参数——纯读不涉及锁；分工：要内容用 find，只问有没有用 exist
  5. 命名对仗：`find` / `exist`，见模板即知语义
- **来源**：用户口述，2026-12-03
- **与规范的关系**：同上，代码级细节参考。

## 外键字段 → 表名方法（返回对应记录）
- **场景**：表中添加了外键字段（如 `ItemId`、`SalesId`），该表就应实现方法返回对应主表记录缓冲——**方法名就是表名**：`inventTable()`、`salesTable()`。
- **代码**：`code/table-fk-method.xpp`（签名按 find 惯例推导，团队如有固定写法以此为准）
- **要点**：
  1. 键字段存在才有该方法；多个来源表各写一个
  2. 内部基于主表 find 单点收口（缓存、锁语义）
  3. 价值：调用方不关心键字段名，`myTable.salesTable()` 直接拿缓冲
- **来源**：用户口述，2026-12-03
- **与规范的关系**：不冲突；find/exists 骨架之上的组合惯例。

## InitFrom[TableName] 方法（来源字段批量赋值）
- **场景**：表的很多字段来源于其他表，创建 `InitFrom<TableName>` 方法集中赋值，后续代码调用复用。
- **代码**：`code/table-initfrom.xpp`
- **要点**：
  1. 同一来源表的所有派生字段收在一个方法里；不同来源表各一个
  2. 不在业务代码里散落逐字段赋值
  3. 价值：主表加字段只改一处；字段来源清晰可审计，避免复制粘贴漏字段
- **来源**：用户口述，2026-12-03
- **与规范的关系**：不冲突；"重复代码块提取为方法"的表层具体化。

## 标准表方法的职责分工（代码放对方法）
- **场景**：任何表层逻辑落地前，先按职责选对标准方法——放错方法是评审高频问题。
- **前提/边界**：跨多表或复杂处理仍走规范的"业务逻辑写类"；参考标本：**InventTable 表方法齐全**（PackagesLocalDirectory 下 AxTable/InventTable.xml），写之前可对照。
- **职责映射**（无固定代码，按语义落位）：

| 方法 | 放什么 | 典型触发 |
|---|---|---|
| `initValue` | 初始化值（新记录默认值） | insert 前框架自动调用 |
| `modifiedField` | 字段值**变化**后需要的**逻辑操作**（联动、派生值） | 用户/代码改字段值后 |
| `validateField` | 字段值**变化**后的**校验** | 同上，校验失败返回 false 阻止修改 |
| `validateWrite` | **保存记录**时的数据校验（跨字段/整体一致性） | 保存前框架自动调用 |
| `validateDelete` | **删除记录**时的校验（引用检查等） | 删除前框架自动调用 |

记忆口诀：**初始化找 initValue；变化后动手用 modifiedField；变化后把关用 validateField；保存把关 validateWrite；删除把关 validateDelete。**

常见错位：
- 把字段联动写进 validateField（它是校验不是操作）→ 应写 modifiedField
- 把整体保存校验拆散到各 validateField → 跨字段一致性应写 validateWrite
- 删除前检查写在业务类里手动调 → 应写 validateDelete 让框架统一执行

- **来源**：用户口述，2026-12-03
- **与规范的关系**：不冲突，是规范"表层代码严格限于表自身相关逻辑（find/exist/validate 等）"的粒度细化。

## 覆盖系统方法的细节与坑（AX2009 书摘印证，书页 69–75）
- **场景**：实际覆盖 initValue/validateField/modifiedField/validateWrite 等方法时的实现细节——上表分工的"怎么写对"。
- **经验**：
  1. 覆盖系统方法**必须 `super()`**（否则父类逻辑失效）；所有表实例的系统方法继承自 xRecord。
  2. 书的 find/exist 版本均带 `index hint`（InventTable 用 `ItemIdx`）：find 里 `inventTable.selectForUpdate(_update)` 先行 + 空键短路；exist 是 `return itemId && (select RecId from inventTable index hint ItemIdx where ...).RecId != 0;`——与上面两节的样板一致（样板 exist 用 `PurchIdx`）。书称"应为所有表实现 find/exist，是 AX 标准范式要求，但非强制"。
  3. `initValue()`：窗体新建行自动调用；**纯代码新建记录时不会自动调用，必须显式调用**——流水号/单据编号/默认值放这里要特别注意调用路径。
  4. `validateField(fieldId)`：字段值改变并失去焦点时触发；先 `super()`（外键/必填合法性由父类校验），再针对 `fieldNum(表,字段)` 判断，失败用 `checkFailed()`。
  5. `modifiedField(fieldId)`：**validateField 返回 true 才触发**；用于基于该字段的联动赋值（改客户账号→同步发票账号）。这条解释了上面职责分工里"变化后动手 vs 变化后把关"的先后顺序。
  6. `validateWrite()`：保存前触发，返回 false 阻止保存；跨字段一致性校验放这里（示例：发票账户币种 == 本表币种）。
  7. `insert()/update()`：如覆盖，代码放 `super()` 前/后语义不同（super 前尚未落库）；书建议把同步数据的代码挪到这两个方法里。
  8. **`write()` 系统永不自动触发**（只能代码显式调），弊大于利——"最好忘记它的存在"，校验/同步别放这里。
  9. `validateDelete()/delete()`：删除前校验（`checkFailed` 阻止），`delete()` 里 super 前后分别表示"尚未删/已删"。
  10. `orig()`：取最后一次提交到 DB 的记录值，用于对比修改前后（如 modifiedField 里打印旧值/新值）。
  11. `aosValidateDelete/Insert/Read/Update`：AOS 层验证，由 insert/update 的 super 调用，返回 false 抛 Exception::Error。
- **代码**：`code/xpp-book-table-methods.xpp`
- **来源**：《AX 2009 企业开发指南》第 3 章书摘（2026-12-03 提取，2026-12-04 并入本文件）
- **与规范的关系**：不冲突，且印证用户口述的职责分工；补充 super()、触发顺序、initValue 代码路径三个坑。
