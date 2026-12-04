# SysOperation 批处理与数据清理作业经验（通用）

> 适用前提：本主题经验提炼自 HSO 项目 BON 集成清理作业（2026-12）的实际开发过程，2027-01 由用户确认升级为通用级。
> 其中"菜单项双件套"为 HSO 项目现状惯例，在其他项目使用前先确认该项目惯例。

## SysOperation 菜单项模式：不建独立 Controller 类
- **场景**：新建可批处理的 SysOperation 功能，要挂 Action 菜单项时。
- **前提/边界**：HSO 项目现状如此（`HSOBONIntegrationStagingProcess`、`HSOBONAutoSettlement` 同构）；
  其他项目若规范要求 Controller 三件套，以该项目规范为准。服务入口方法**不加** `SysEntryPointAttribute`。
- **经验**：菜单项 `Object=SysOperationServiceController`（ObjectType=Class），
  `Parameters="服务类名.方法名"`，`SubscriberAccessLevel.Read=Allow`；菜单元素内同样写一份 `Parameters`。
  框架会根据服务方法的契约参数自动生成对话框并绑定数据契约，无需 Controller 类。
- **来源**：用户口述 + 项目既有代码对照，2026-12
- **与规范的关系**：需留意——Skill 模板是 Contract+Service+Controller 三件套，HSO 项目惯例为双件套。

## 契约参数校验与默认值的接口类
- **场景**：SysOperation 契约需要参数校验或默认值时。
- **前提/边界**：不适用于 RunBase 老模式。
- **经验**：
  - 校验：契约类 `implements SysOperationValidatable`，实现 `validate()`，非法时 `checkFailed(...)` 返回 false；
    框架在对话框确定后、服务执行前自动调用，服务内不要再重复校验（服务内用 `throw error(...)` 只作兜底）。
  - 默认值：契约类 `implements SysOperationInitializable`，实现 **`initialize()`**（方法名不是 RunBase 的
    `initParmDefault`，以 XREF `/Classes/SysOperationInitializable/Methods/initialize` 为准），
    内部用 `this.parmXxx(默认值)` 赋值；仅当用户无 SysLastValue 保存值时才会调用。
- **来源**：用户口述 + XREF/标准类 `InventAgeGroupDimContract` 对照，2026-12
- **与规范的关系**：不冲突（Skill frameworks.md 只说契约字段带 DataMemberAttribute，未覆盖这两个接口）。

## 数据契约成员可以不用 EDT：基础类型 + Label/HelpText Attribute
- **场景**：契约参数找不到无国家限制的合适标准 EDT 时。
- **前提/边界**：仅限 SysOperation 对话框参数；表字段仍然必须用 EDT（那是规范，不因此松动）。
- **经验**：标准 EDT `NumberOfDays` 带 `CountryRegionCodes=HU`，非匈牙利上下文下对话框参数**不显示**——
  这是引用标准 EDT 前必须检查的属性。此类场景契约成员直接用基础类型（如 `int`），
  在 parm 方法上用 attribute 指定显示（样板见 `code/sysoperation-contract-attributes.xpp`）。
  **标签引用不要用 `literalStr()` 包裹**（用户明确要求）。
- **来源**：用户口述，2026-12
- **与规范的关系**：需留意——Skill"所有字段必须用 EDT"指表字段；契约参数属对话框显示层面，可直接基础类型。

## 数据清理作业的删除策略
- **场景**：新建"按保留天数清理日志/暂存数据"类作业时。
- **前提/边界**：新项目、无存量数据的直接删除；超大数据量（亿级）另议分块或分次运行。
- **经验**：
  - 标准系统无全局清理框架可挂接（XREF `Class/%Clean%|%Purge%` 均为各自独立批处理类），清理功能独立新建。
  - 不依赖表级联：**自叶子表到根表逐表显式 `delete_from ... where CreatedDateTime <= cutoff`**；
    顺带避免父表集合式删除因 Cascade/Restricted 删除动作回退逐行。
  - 每表删前 `select count(RecId)` 取行数，删后 infolog 报告（标签带 %1/%2 占位）。
  - 权限只建 **Maintain 一个**（EntryPoints Grant：Read+Update+**Delete**），不建 View 成对——用户口述，
    与 Skill"Maintain/View 成对"默认不同。
  - 清理菜单挂项目自有菜单的 PeriodicTasks 子菜单。
- **来源**：用户口述 + 开发实践，2026-12
- **与规范的关系**：需留意——权限成对规则与删除分块建议均被用户明确简化。

## 元数据检索小坑
- **场景**：在 PackagesLocalDirectory 检索标准元素源码、或用 DYNAMICSXREFDB 查接口实现时。
- **前提/边界**：本机元数据目录结构非完全标准布局时适用。
- **经验**：
  - 标准包部分元素不在 `<Package>\AxClass\` 直下，可能在 `<Package>\XppMetadata\...` 或
    `<Package>\Foundation\AxClass\` 等子树（本机观察到）；`search_file` 直连常见路径报 ENOENT 时先列目录再定位。
  - XREF `dbo.[References].Kind` 是数值列（tinyint），`WHERE Kind = 'Implements'` 会报类型转换错误，
    查"类实现了某接口"用数字值（如 3）过滤。
  - 全库 `search_file` 容易超时（10s），优先按包路径缩小范围或用 `Get-ChildItem -Filter`。
- **来源**：开发实践，2026-12
- **与规范的关系**：不冲突（XREF 配方在 skill 的 development-workflow.md，此处是补充坑点）。
