# 命名规范与 AOT 元素准则

## 解决方案与项目（VS 层）
- 每个 Extension work item（F/R/I DD）一个 Solution；每个 Task 一个 Project。
- Solution 命名：`<Prefix>_[F|R|I]DD###_PascalCaseName`
- Project 命名：`<Prefix>_[F|R|I]DD###_<taskId>_PascalCaseName`
- **开发期实际惯例（磁盘观察）**：`<模型>_<人名或任务号>_<特性>_<YYYYMMDD>`（如 `HSO_Roy_BONInterface_20261105`、`THK_7466_BBGUAT053_20250410`）；FDD 模式用于交付归档。
- 新项目启动清单/构建设置核对：`assets/project-templates/README.md`；`.rnrproj` 骨架：`AxProjectTemplate.rnrproj.xml`（ProjectGuid 必须 VS 生成）。

## 扩展对象命名（强制）
- 表/窗体/视图扩展元素名：`元素名.<ModelName>`（例：`SalesTable.HSO`）；每个 Model 一个扩展表。
- 扩展类（ExtensionOf）：`<Prefix><被扩展对象><Table/Class/Form>_Extension`
  - 例：`HSOSalesTableForm_Extension`
- 窗体相关嵌套扩展类：
  - 控件：`<Prefix><FormName>Form_<ControlName>Control_Extension`（例：`HSOCustTableForm_EInvoicePropertiesControl_Extension`）
  - 数据源：`<Prefix><FormName>Form_<DataSourceName>DS_Extension`
  - 数据字段：`<Prefix><FormName>Form_<DataSourceName>DS_<DataFieldName>Fld_Extension`
- 事件处理器类：`<Prefix><OriginalObject><Type>_EH`，且与扩展类分开，不在同一类中混放。
- 视图后缀 `View`；表映射后缀 `Map`。

## 其他新建 AOT 对象
- 对象名必须带前缀；**对象内部的嵌套元素（字段、方法）不加前缀**。
- 表名：准确的单数名词（`HSOSalesRepresentative`，不是 `HSOSalesRepresentatives`）。

## Base Enum
- 新建非扩展枚举 `IsExtensible = false`；仅当要向标准可扩展枚举加值时用枚举扩展（新值无固定整型，禁止写依赖整型值的逻辑，如比较大小）。
- 必须有 Label 和 HelpText，且两者内容必须不同。
- 枚举值显式递增编号（HSO 惯例）；**已发布枚举的值禁止删除**，废弃时把 Label 标注为 "(not in use)"，避免历史数据悬挂与值空洞（参考 HSOBONIntegrationType 缺 Value 5 的存量教训）。
- 标签优先复用标准标签（如 @SYS302=Customer），新语义才建 @HSO: 标签。
- "固定核心值走逻辑 + 未来各项目追加"模式：参考 HSOBONIntegrationType（IsExtensible=true + 固定值显式编号）。
- 新建枚举/扩展一律用模板：`assets/table-templates/AxEnumTemplate.axenum.xml`、`AxEnumExtensionTemplate.axenumextension.xml`。

## Extended Data Type
- 表主键字段所用 EDT，其 References 节点必须指向该表。
- 修改标准 EDT 的 Label/StringSize/HelpText 用 EDT 扩展。
- 新建 EDT 一律用模板 `assets/table-templates/AxEdtTemplate.axedt.xml`：`Extends` 为可选项——有语义匹配的标准 EDT 可继承，没有则直接基础类型起步；Label + HelpText 必填且内容不同；金额类直接用标准 Amount 系 EDT 不自建。
- 规则变更（2026-12-03，用户调整）：**新 EDT 不强制 Extends 继承**。HSO 存量 HSOBONBatchId/HSOBONRecordId/HSOBONAccountingSet（无 Extends）按现规则属正常做法，无需整改。

## 表
- 必须有主索引和聚簇索引。
- 所有字段必须归属至少一个字段组；可建 `Overview` 字段组放最重要字段。
- 必须填 DeveloperDocumentation。
- 索引按数据结构和常用 select 模式设计，避免过多索引（写放大）。
- 代码中用 insert/update/delete 方法则必须配套 validateWrite/validateDelete。
- 适用时提供 find 和 exist 方法。
- 新表默认**不**建 Data Entity，除非功能文档明确要求。
- TableGroup 常用取值：Main（静态基础数据）/ Group（分类数据）/ Parameter（配置）/ Transaction（交易数据）/ WorksheetHeader / WorksheetLine / Miscellaneous（兜底，尽量不用）。
- CacheLookup：
  - `NotInTTS`：Transaction 表适用（键缓存，事务内强制读库）
  - `Found`：Main/Group 表适用
  - `FoundAndEmpty`：空记录也是有效结果的场景（如价格/折扣表）
  - `EntireTable`：仅参数表等全表一记录或极少记录的场景，用错严重影响性能
- 逐一核对表属性默认值是否正确。

## 窗体
- 新窗体必须指定 Form Pattern（Style 模板）和 Title datasource。
- 网格所用数据源需要有索引支撑。
- 场景→Pattern 对照与模板：`assets/form-templates/README.md`——模块参数=TableOfContents（参考 VendParameters/HSOBONIntegrationParameters）、主数据=Details Master（VendTable）、单据头行=Details Master+行网格（InventJournalCount）、多记录设置=Simple List（SalesPool/HSOBONInterfaceMappingTable）。
- 控件命名 `<DS>_<字段>`；网格列一律绑 EDT；参数表单 DS 禁增删；窗体代码只留 UI 逻辑（DS/DS 字段层，不写控件层）。

## 类
- 扩展类必须 `final`（扩展类不可再被继承/扩展）。
- 事件处理器独立成类；尽量不用事件处理器。
- 用 `const`（常量）替代宏（宏已不推荐）。
- 新建类一律用模板 `assets/class-templates/`（README 按场景选）：COC 扩展 / 事件处理器 / SysOperation 双件套 / 数据契约；COC 包装签名完全一致、默认值不写进签名、`next` 强制。
- BON 集成新增接口类型按 HSO 模型既有模式：契约（DataMember 与 Staging 字段同名）→ Staging 表 → 服务类挂 `HSOBONIntegrationAttribute` → `HSOBONIntegrationService` 加入口方法（集合参数必须 `[AifCollectionType]`）。

## 查询（Query）
- 固定取数用 AxQuery 元数据；动态过滤在代码里 clone 后追加（SysDa/SysQuery），不写死在元数据。
- `DynamicFields Yes` 仅限内部固定取数；Union/对外暴露查询用显式字段列表。
- Union 查询每个 RootDS 字段数量、顺序必须完全一致；新表加入时字段插到同一位置。
- 查询扩展文件名 `原查询.<Model>.xml`；加字段用 `<Fields>` + `Parent` 指向 DS 名；**禁止空壳扩展**。
- 查询类 `[Query] extends QueryRun` 保持空体，逻辑写在调用方类。

## 视图（View）
- 视图只读，禁止当表用；`SubscriberAccessLevel Read Allow` 开放 BI/OData。
- 首选查询引用式（`<Query>` 指向已有 AxQuery，视图随查询更新）；一次性多表连接用内联 ViewMetadata + 显式关系三元组（Field/JoinDataSource/RelatedField）。
- 语境语义不同的源字段重命名（`RecId→StagingRecId`）；可过滤的派生列用可计算列（`AxViewFieldComputed` + server str 静态方法），display 方法仅限显示。
- 模板：`assets/query-templates/AxViewQueryBasedTemplate.axview.xml`、`AxViewMetadataTemplate.axview.xml`。

## 标签文件（Label File）
- 每个 Extension 一个标签文件：`<Prefix>_[F|R|I]DD###`（例：`HSO_FDD001`），无其他文字。
- 跨方案通用标签放通用文件：`<Prefix>`（例：`HSO`）。
- 标签描述需引用相关功能（`HSO_FDD001_SalesOrderCompletion`）；不以句点结尾；对象上 Label 与 HelpText 必须不同；必须核对翻译。

## 安全
- 新 Display 菜单项：需要 `<MenuItemName>View` + `<MenuItemName>Maintain` 两个权限。
- 新 Action/Output 菜单项：需要 `<MenuItemName>Maintain` 权限。
- 其他 privilege/duty/role 由功能文档指定。
- **菜单项命名与目标对象同名**；Action 类型 SysOperation 直调时 `Parameters=<ServiceClass>.<Method>`（HSO 惯例）。
- **每个菜单项必须被权限覆盖**（Maintain/View 成对；操作类入口 Grant=Read+Update 进 Maintain）——模板：`assets/menu-templates/`（含 README 交付闭环）。
- 模块菜单用标准子菜单组：Setup（@SYS333869）/ PeriodicTasks（@SYS76406）/ InquiriesAndReports；元素只引用 MenuItemName。
- 存量提醒：HSO 模型现有 7 个菜单项均无 AxSecurityPrivilege（目录为空），标准角色不可见；新交付必须带权限，存量整改另行决策（参考 THK_BBG 的 Maintain/View 成对样板）。
