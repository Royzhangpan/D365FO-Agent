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
