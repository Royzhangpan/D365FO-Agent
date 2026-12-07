# D365FO 编码经验库（隔离容器）

> **隔离声明**：本目录是个人编码经验的参考知识库，与 `skills/d365fo-dev-standards` 开发体系完全隔离。
> 经验条目不是规范、不进标准包、不参与 Export/Init 分发。

## 目录结构（基础/业务双轨分类，2026-12-04 重构）

```
knowledge/d365fo-coding-experience/
├── basic/                 # 基础编码经验：怎么写一个东西（按 AOT 类别分）
│   ├── table/             #   Table：表方法、表结构、缓存、RecId…
│   ├── class/             #   Class：批处理/SysOperation…
│   ├── form/              #   Form：窗体方法、数据源、控件/Grid、图片、树、下拉框、向导…
│   ├── common/            #   跨类别约定（X++ 命名等，不属单一 AOT 类别）
│   └── …                  #   query/edt/enum 等按需增
├── business/              # 业务编码经验：怎么实现一个业务功能（按模块分）
│   ├── sales/  purchasing/  inventory/  finance/  production/   # 按需增
├── projects/              # 项目级经验：仅在对应项目上下文参考，内部同样按 basic/business 归档
│   └── <项目名>/           #   如 Bluebell（项目名，不是模型名/公司前缀）
├── code/                  # 代码示例（一例一文件，各级条目共用）
└── scripts/               # 导出/安装脚本
```

**检索路由（Agent 查经验时按此定位）**：
1. 先判轨——"怎么写一个表/类/窗体/批处理"→ `basic/`；"怎么实现建销售订单/过账装箱单"→ `business/`
2. 再判类——basic 按 AOT 类别（table/class/form/…，跨类别的约定在 `common/`）；business 按模块（sales/purchasing/inventory/finance/production/…）
3. 最后读对应 `<topic>.md`；需要代码再按文件名指针读 `code/`

- **入类判断**：条目由用户指定（基础/业务 + 类别/模块）；用户未指定时 Agent 按上述路由规则归位并向用户确认。
- **项目级判定**：依赖特定项目现状/惯例（如项目框架类族、菜单挂接位置、项目菜单命名）或项目内验证过的做法 → `projects/<项目名>/`（内部同样按 basic/business 归档）。**按项目名归档，不用模型名或公司前缀**（例：当前项目 Bluebell → `projects/Bluebell/`；HSO 是公司简称与对象前缀，不是项目）。
- **使用边界**：项目级条目只在当前项目代码库中参考，跨项目时视同不存在；`basic/` 与 `business/` 顶层条目任何 D365FO 项目均可参考。

## 使用规则（Agent 必读）

1. **只参考，不当规范**：编码过程中可查阅本库寻找类似场景的处理经验，但引用时只能说"经验库中有类似案例"，**不得当作规则依据或强制要求**。
2. **冲突裁决**：经验与开发体系规范冲突时，一律以规范为准；若经验确实更优，向用户提出"是否升级为规范"，经用户同意后改规范文件，而不是直接套用经验。
3. **不回写**：本库内容不得被复制进 skill 的任何文件（SKILL.md / references / assets）。
4. **标注前提**：经验条目必须带适用场景与前提条件，避免过度泛化。
5. **代码外置**：所有代码示例放 `code/` 子目录（一例一文件），条目内只留文件名指针与要点——需要写代码时才读对应文件，减少上下文 token 占用。
6. **先看级别再用**：引用经验前先确认其所在级别；项目级经验不得用于其他项目的方案或交付说明。
7. **项目归属前置**：写代码 / 改元数据前，先向用户确认当前项目名；**用户未指定 → 按新项目处理**，新建 `projects/<新项目名>/`（含 `basic/`、`business/`），本次**所有修改项**（元素清单、TDD、决策记录、项目级经验）都归档到该项目目录下，不得散落或留在顶层。

## 条目格式

每个主题一个文件（`<topic>.md`），条目格式：

```markdown
## <经验标题>
- **场景**：<什么时候适用>
- **前提/边界**：<不适用的情况>
- **经验**：<具体做法/坑/结论>
- **来源**：用户口述，<日期>
- **与规范的关系**：不冲突 / 需留意（一句话）
```

## 分发（自包含，与标准包平行）

- **导出**：`scripts\Export-CodingExperience.ps1` → 桌面 `d365fo-coding-experience_<日期>.zip`（含自身脚本与 manifest）
- **安装**：目标机运行 `scripts\Init-CodingExperience.ps1 -ZipPath <zip>` → 装到 `~\.codebuddy\knowledge\d365fo-coding-experience\`（旧版自动备份；README 若缺隔离声明会自动补写）
- **隔离不变**：分发只复制本库文件，永远不会与 `d365fo-dev-standards` 标准包合并；目标机上的 Agent 依然按本 README 的隔离规则使用本库
- Init 无交互确认——本库不含强制规则，无需档位/Model 配置

## 主题文件索引

### 基础（basic/）

| 文件 | 主题 |
|---|---|
| `basic/table/table-properties.md` | 表属性（数据字典同步 / 创建与命名惯例 / 表属性要点） |
| `basic/table/table-fields.md` | 表字段（新建字段四法 / 字段组 AutoReport/AutoLookup / 系统字段产生条件 / RecId/recVersion） |
| `basic/table/table-methods.md` | 表方法（find / exist / 外键表名方法 / InitFrom / 标准方法职责分工 + 覆盖系统方法的细节与坑） |
| `basic/table/table-indexes.md` | 表索引（主索引 vs 聚簇索引 / ≤10 个索引 / DataAreaId 自动入索引） |
| `basic/table/table-cache.md` | 表缓存（命中 4 条件 / forupdate / EntireTable / SysFlushData） |
| `basic/table/table-buffer.md` | 表缓冲区运行时语义（表变量引用/data()/buf2buf / 临时表 setTmp/TTS/doInsert） |
| `basic/table/table-relations.md` | 表关联与删除（Relations / 多态与通用关联 / DeleteActions 四类型） |
| `basic/class/sysoperation-batch.md` | SysOperation 批处理与数据清理作业（菜单项双件套惯例 / Validatable+Initializable 接口 / 契约参数基础类型+Attribute / 清理删除策略 / 元数据检索坑点） |
| `basic/class/multi-thread-batch.md` | 多线程批处理三件套（分组 RecId 经 `parmRecordRecIds` 挂任务实例 / 枚举器只消费一次并补尾组 / `this.batchInfo()` 判批处理 / batchSize 与并行度 / 三件套模板在 `code/`） |
| `basic/class/file-upload.md` | 文件上传 / Excel 导入四件套（`pack()`/`unpack()` 传容器 / OK 按钮上传完成前禁用 / 固定同步运行 / 逐行事务+重试守卫 / 四件套模板在 `code/`） |
| `basic/common/cross-company.md` | 跨公司（changeCompany 清缓存 / crossCompany / 虚拟公司共享规则） |
| `basic/common/invent-dimension.md` | 新增/扩展库存维度（跨 EDT / 维度值表 / InventDim / 库存表 / 宏 / InventDimCtrl_Frm / 升级脚本的改动清单；宏漏改与缓存不清等坑） |
| `basic/form/form-methods.md` | 窗体方法与全局实例（element/`_ds`/`_q`/`_qR` 隐式 API、方法清单与触发时机、编码位置分工） |
| `basic/form/form-datasource.md` | 窗体数据源（关联与 LinkType / 动态关联 clearDynalinks / 三级访问控制 / range+RangeStatus / DS 建记录三步） |
| `basic/form/form-controls.md` | 控件与 Grid 交互（控件选型表 / 多选取行 / Map 虚拟勾选列 / displayOption 行色 / 屏蔽排序 / 分割与模式窗体 / SysOperationProgress） |
| `basic/form/form-dimension-control.md` | 财务维度控件三形态（①内置 SegmentedEntry 只选科目 ②SegmentedEntry+ComboBox 科目配 AccountType ③自定义控件 DimensionEntryControlLine 绑 DimensionEntryControl 只管维度；字段都是 Int64 组合 RecId；LedgerJournalTrans 无 AccountNum 物理字段） |
| `basic/form/form-display-edit.md` | Display/Edit 计算字段（不可筛选排序 / 逐行重算的性能 / cacheAddMethod / BP 抑制） |
| `basic/form/form-images.md` | 图片存取（CompanyImage vs DocuRef / Window 控件 / ImageListAppl 预加载） |
| `basic/form/form-tree.md` | 树形控件（按标准窗体 BOMDesigner/BOMTree 实证：expanding 懒加载 + selectionChanged 用 FormTreeItem / addTreeItem 真实签名与 `_children` 占位 / 拖放三落点模型 / 全量构建的 lock-unLock） |
| `basic/form/form-runtime.md` | 运行时窗体与控件（用代码开窗体 Object 声明法 / controlMethodOverload 命名规则 / RunBase 对话框字段 fld9999_1_lookup / 窗体对话框） |
| `basic/form/form-lookup.md` | 下拉框四种做法（自动 / SysTableLookup 动态 / 临时表 parmTmpBuffer / 窗体下拉框；“下拉框不是校验”等三坑） |
| `basic/form/form-wizard.md` | 向导（SysWizard 类+Tab 窗体、validate 只校当前步、幂等回退、步数控制） |
| `basic/map/map.md` | 表映射 Map（字段映射复用 / AddressMap 范例） |
| `basic/view/view.md` | 视图 View（四节点 / 聚合自动 Group by / 只读） |

### 业务（business/）

| 文件 | 主题 |
|---|---|
| `business/purchasing/purch-line-registration.md` | 采购订单行收货登记（InventTransWMS_Register 五步模式：行定位→维度覆盖→登记器初始化→登记行赋值→updateInvent；staging 表驱动） |
| `business/finance/cust-auto-settlement.md` | 客户未结交易自动结算（CustVendOpenTransManager：符号定方向 / PostingProfile 一致 / SpecTrans 防重标记 / 循环内重读剩余金额 / 指定结算过账日期） |


### 项目级（projects/<项目名>/，仅对应项目上下文使用）

| 文件 | 主题 |
|---|---|
| `projects/Bluebell/basic/bon-integration-interface.md` | BON 集成接口类型四类元素（契约/Staging 表/服务类挂 `HSOBONIntegrationAttribute`/入口类注册）与配套枚举、EDT、查询视图、菜单权限惯例；5 个已实现类型可作蓝本 |

### code/ 代码文件索引
- `table-find.xpp` / `table-exist.xpp` / `table-fk-method.xpp` / `table-initfrom.xpp`：用户口述表方法样板
- `xpp-book-syn-table.xpp`：逐表 DB 同步
- `xpp-book-cache.xpp`：缓存命中条件 + forupdate
- `xpp-book-buffer-semantics.xpp`：表变量引用/data()/buf2buf()/临时表数据区
- `xpp-book-company.xpp`：changeCompany / crossCompany
- `xpp-book-table-methods.xpp`：覆盖系统表方法 + 书本版 find/exist
- `xpp-book-temporary.xpp`：setTmp / doInsert / TTS / 传址
- `sysoperation-contract-attributes.xpp`：契约成员基础类型 + Label/HelpText Attribute 样板
- `purch-line-registration.xpp`：采购行收货登记（InventTransWMS_Register 模式）
- `cust-auto-settlement.xpp`：客户未结交易自动结算（CustVendOpenTransManager 模式）
- `xpp-book-form-datasource.xpp`：窗体数据源（range/缓存/访问控制/动态关联/DS 建记录）
- `xpp-book-form-grid.xpp`：Grid 多选取行、Map 虚拟勾选列、行颜色、屏蔽排序、SysOperationProgress
- `xpp-book-form-images-tree.xpp`：DocuRef 图片显示、ImageListAppl 预加载、树形控件封装
- `xpp-book-form-runtime.xpp`：代码开窗体、运行时控件重载、RunBase 对话框字段、窗体对话框
- `xpp-book-form-lookup.xpp`：动态下拉框、临时表下拉框、Group By 去重、窗体下拉框
- `xpp-book-form-wizard.xpp`：SysWizard 向导骨架
- `xpp-book-invent-dim.xpp`：库存维度宏查询、findOrCreate、InventDimCtrl_Frm 挂接、清缓存
