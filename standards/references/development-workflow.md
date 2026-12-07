# 需求分析流程（FDD → TDD 审核 → 编码）

接到需求（FDD 文档或简略描述）后的固定流程：
**阶段 -1 项目归属确认** → **阶段 0~4 分析** → 产出 **元素清单** → 汇成 **TDD 技术设计文档** → **用户审核（硬门禁）** → 审核通过后才按清单逐项落模板编码。

## 阶段 -1：项目归属确认（先于一切分析，硬规则）

动代码前第一件事：报出当前项目名请用户确认（"当前项目：Bluebell，是否继续？"）。

- **用户指定了项目** → 使用该项目；与"项目配置"里的默认值不同时，立即更新配置中的项目名称。
- **用户未指定项目** → 按**新项目**处理：向用户取得项目名，在 `knowledge\d365fo-coding-experience\projects\<项目名>\` 下建 `basic\`、`business\`，并把项目名写入配置。
- 本次**所有修改项**（TDD 元素清单、项目级经验条目、决策与偏离项、待办）全部归入该项目目录；只有跨项目通用的做法才进 `basic\`/`business\` 顶层。
- 项目归属未确认前，**禁止创建元素、禁止写代码**（与 TDD 审核门禁同等效力）。

> **审核门禁（硬规则）**：TDD 未经用户明确确认（"审核通过 / 同意，开始开发"）之前，**禁止创建任何 AOT 元素、禁止写任何代码、禁止修改任何项目**。分析阶段只允许只读操作（查 XREF、读标准代码、读模板文档）。用户提出修改意见时：先改 TDD 再重新提交审核，不带意见的修改也要复述确认。

## TDD 文档结构（审核用）

分析产出直接汇成以下结构，缺一节都退回补齐：

1. **需求概述**：FDD 号/简述原文要点 + 五要素（业务对象/交互方式/数据流向/触发方式/权限边界）
2. **元素清单表**（核心）：`元素类型 | 名称 | 新建或扩展 | 关键决策（EDT/Pattern/CoC 点位/模板）`——按数据层→UI 层→逻辑层→配套元素顺序
3. **标准代码参考**：XREF 定位配方结果摘要（INBOUND 调用方 / OUTBOUND 依赖链），说明"扩展点选在哪、参考了哪个标准实现"
4. **偏离项**：任何偏离本 Skill 规范的决策 + 理由（必须用户在此确认）
5. **风险与遗留问题**：DBSync 影响、权限边界待定项、存量缺口（如 HSO 菜单项无权限）
6. **验证方式**：编译/App Checker/权限覆盖 + 功能验证步骤

## 阶段 0：需求拆解

从 FDD/简述中提取五件事：
1. **业务对象**：动的是哪块数据（主数据 / 交易单据 / 集成数据 / 参数）？
2. **交互方式**：用户在哪里操作（现有界面加字段 / 新界面 / 批处理 / 无界面集成）？
3. **数据流向**：入站 / 出站 / 内部处理？
4. **触发方式**：手动按钮 / 批处理定时 / 事件联动？
5. **权限边界**：谁能看谁能改（决定 Maintain/View 拆分）？

**标准优先检查**：标准功能里有没有同款？有 → 扩展路线（表扩展 + 窗体扩展 + CoC），没有 → 新建路线。

## 阶段 1：数据层（表）

| 问题 | 决策 | 入口 |
|---|---|---|
| 数据归属标准表？ | TableExtension + 字段（`元素名.<Model>`） | 表扩展模板 |
| 独立业务/集成/参数？ | 新表，按场景选 6 模板之一 | `assets/table-templates/README.md` |
| 每个字段用什么 EDT？ | 决策树：来源表可复用？语义最近标准 EDT？主键？ | `references/fields-and-edt.md` |
| 需要哪些表方法？ | find/exists 兜底 + 业务逻辑（表层允许的部分） | `references/code-quality.md` 代码放置 |
| 新字段进索引吗？ | 网格/查询用的字段必须有索引支撑 | `references/naming-and-elements.md` |

清单记录格式：`表（新建/扩展）→ 字段（EDT，新建/标准）→ 表方法 → 索引 → 枚举（新枚举?）`。

## 阶段 2：UI 层（Form）

| 问题 | 决策 | 入口 |
|---|---|---|
| 复用标准界面？ | FormExtension + 嵌套 CoC（DS/数据字段/控件三类，各自独立扩展类） | `references/extensions.md` |
| 新界面？ | 按 FDD 场景选 Pattern：参数=TableOfContents / 主数据=DetailsMaster / 单据头行=DetailsMaster+行网格 / 多记录设置=SimpleList | `assets/form-templates/README.md` |
| 窗体里的按钮触发什么？ | 每个新增按钮 → 后面对应 Action 菜单项或 CoC 方法（阶段 3 联动） | — |

## 阶段 3：逻辑层（类）

| 问题 | 决策 | 入口 |
|---|---|---|
| 逻辑挂在标准对象上？ | CoC 扩展（表/类/窗体）或事件处理器（独立类） | `assets/class-templates/` |
| 新业务入口？ | SysOperation（单线程）/ 项目既有集成框架（框架细节属项目经验，不在本规范包） | `assets/class-templates/README.md` 场景表 |
| 需要参考标准代码吗？ | 见"标准代码定位"节 | 本文档下方 |
| 需要逻辑收口吗？ | 多调用点的公共逻辑下沉服务类；构造禁 switch → SysExtension/Enum 属性派发 | `references/code-quality.md` |

## 阶段 4：配套元素（交付闭环清单）

每个 FDD 元素清单必含以下核对项：
- [ ] 菜单项（类型?）+ **Maintain/View 成对权限**
- [ ] 模块菜单挂接（哪个子菜单组?）
- [ ] 查询（固定取数?）/ 视图（报表/BI?）
- [ ] 数据实体（OData/DMF 出站时）
- [ ] 标签文件（`HSO_FDD###` 新建 + 翻译核对）+ Feature Management（需要开关吗?）
- [ ] 项目归属（哪个模型? 新项目还是搭现有项目?）

## 标准代码定位（精确找到要参考的代码）

**核心工具：交叉引用数据库 DYNAMICSXREFDB**（Windows 凭证直连，已验证；连接命令见 `code-examples/xref-recipes.sql` 文件头）。

### 表结构（三张核心表）

| 表 | 关键列 | 说明 |
|---|---|---|
| `dbo.Names` | Id, Path, ModuleId | 元素节点，Path 带类型前缀；方法/字段有子路径 |
| `dbo.Modules` | Id, Module | 元素所属模块（HSO / THK_BBG / ApplicationSuite…） |
| `dbo.[References]` | SourceId, TargetId, Kind, Line, Column | 引用边（**References 是保留字，必须加 `[]`**） |

### 两套路径词表（关键！先确认格式再查）

| 风格 | 格式 | 适用 |
|---|---|---|
| plain（元数据层） | `SecurityPrivilege/名`、`MenuItemDisplay/名`、`Table/名`、`Form/名`、`Class/名`、`Enum/名`、`EdtString/名`、`View/名`、`QuerySimple/名`、`DataEntityView/名`、`SecurityDuty/名`、`SecurityRole/名` | 权限/菜单项/元数据级查询（如标准 Find References 产物） |
| slash（代码层，HSO/THK 用） | `/Classes/名`、`/Classes/名/Methods/方法`、`/Classes/名/Fields/变量`、`/Tables/表/Fields/字段`、`/Enums/枚举/EnumValues/值` | **方法级/字段级**精确反查 |

无效结果时先换另一种格式重查。元素前缀模板列表：`SELECT TOP 60 LEFT(Path, CHARINDEX('/', Path + '/') - 1), COUNT(*) FROM Names GROUP BY ... ORDER BY 2 DESC`。

### 三个标准配方（改名字直接跑）

**SQL 全文在 `references/code-examples/xref-recipes.sql`（含连接命令、①②③配方、孤儿核对完整示例、前缀词表工具），需要时才读该文件。**

- **① 反查调用方（INBOUND）**——"这个方法/类/表被谁用"。已验证实例：`/Classes/HSOBONIntegrationServiceBase/Methods/processRequest` 的 INBOUND 精确返回 5 个接口实现方法（InventoryAdjustment/InventoryTransfer/PurchaseInvoice/SalesInvoice/SalesPayment）。
- **② 正查依赖（OUTBOUND）**——"参考标准代码前先看它调了什么"（画调用链）。
- **③ 孤儿核对**——XREF 引用边 vs axdb 元数据表比对，交付前找死权限/死菜单项；同模式可查孤儿类、孤儿 EDT。

### 模块收录现状（2026-12 观察）

- THK_BBG 6 万条、HSO 仅 1941 条（slash 785 + plain 1156）——HSO 交叉引用生成不完整（`GenerateCrossReferences` 开启较晚）。**查 HSO 引用前先确认元素在 Names 里存在**；为保持 XREF 完整，HSO 后续构建保持 `GenerateCrossReferences True` 并定期全量更新。
- 通用入口（XREF 之外的分层反查，XREF 缺数据时兜底）：界面→Form→DS；按钮→菜单项→Object 类；字段→EDT→表链；批处理→Batch 表 ClassId→类。

### Agent 使用规则

接到"参考标准代码"类任务时：先按配方①/② 查 XREF 拿精确调用链（方法级），再读目标代码；不要凭经验猜标准类的入口方法。
