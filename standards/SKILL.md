---
name: d365fo-dev-standards
description: HSO-INT FTECH03 Development standards v2.0 固化。当任务涉及 D365 Finance & Operations X++ 开发、创建/修改 AOT 元素、编写扩展（COC/事件处理器）、代码评审或构建交付时必须应用。这是所有 D365FO 项目的默认规范，仅在用户明确给出项目特别说明时才可偏离。
---


## 项目配置（初始化生成，勿手改）
- **项目名称**: Bluebell（项目级经验归档到 `knowledge\d365fo-coding-experience\projects\Bluebell\`）
- **Model**: HSO
- **对象前缀**: HSO
- **代码规范档位**: HSO
- **自有规范文档**: （无）
- **初始化时间**: 2026-12-07 00:00
- 名称概念区分：**项目名称** = 当前交付项目（如 Bluebell）；**Model** = 代码所属 AOT 模型；**对象前缀** = 新建对象名前缀；HSO 是公司简称，三者互不替代。
- 档位含义：HSO = 完整规范 + 全部"HSO 档位覆盖项"（fields-and-edt.md 的 IgnoreEDTRelation 惯例、THK_BBG 标本引用、标签 en-US/zh-Hant 成对）；HSO 是公司简称，档位为公司级规范，不含任何单一项目的框架细节。
  External = 以"自有规范文档"为准，本 skill 仅提供模板与工作流参考；与自有文档冲突时以自有文档为准。
  Minimal = 仅通用 FTECH03 规范，跳过所有标注"HSO 档位覆盖项"的规则；模板仍按 assets/ 选用，但示例中的 HSO/THK 标本引用只作参考。

# D365FO 开发规范（HSO-INT FTECH03 v2.0 默认规则）

本 Skill 将 HSO International 开发标准文档固化为可执行规则。核心原则按优先级：

1. **只扩展，不覆盖**（extension over over-layering）。扩展看似不可行时，先研究替代方案（如 SysDa、CoC 于未实现方法、Replaceable），不轻易退回事件处理器。
2. **CoC 优先于事件处理器**。使用事件处理器前必须先确认 CoC 无法实现。pre/post handler（PreHandlerFor/PostHandlerFor）现无任何 CoC 不可替代的场景，禁止使用。
3. **命名必须带前缀**（默认前缀 `HSO`，项目另有前缀说明时替换之）。所有新建 AOT 对象前缀化；扩展对象的嵌套新元素也要前缀。
4. **代码必须在编译零错误零警告、BP 检查通过后才能交付**。
5. **代码示例外置省 token**：SQL/代码片段一律独立文件（`references/code-examples/`、模板 XML、`assets/project-templates/AxProjectTemplate.rnrproj.xml`），文档只存文件名与要点说明——需要写代码时才读对应文件，不整文档加载。
6. **先确认项目名，再动代码**：任何写代码 / 创建或修改 AOT 元素 / 改元数据之前，第一件事是向用户报出当前项目名并请其确认（"当前项目：Bluebell，是否继续？"）。**用户未指定项目 → 按新项目处理**：在 `knowledge\d365fo-coding-experience\projects\<项目名>\` 下建 `basic\` 与 `business\`，并把它记入"项目配置"；本次**所有修改项**（元素清单、TDD、项目级经验条目、决策记录）全部归入该项目目录，未归属项目的产出不得交付。

## 任务路由索引（先查这里，再按序加载资产）

| 开发任务 | 按序加载 | 关键提问（动手前向用户确认） |
|---|---|---|
| **动手前（所有任务的前置，最高优先）** | 先报「当前项目：<项目名>」并请用户确认，再进入下方任一任务行；用户未指定 → 按新项目处理（建 `projects\<项目名>\basic` + `business`，改动项全部归入，并把项目名写入配置） | **当前项目名是什么？**（"项目配置"里的项目名称只是默认值；换项目必须当场确认并更新配置，不得沿用旧项目名） |
| **接到需求（FDD/简述）** | ① `references/development-workflow.md`（四阶段分析 → 元素清单 → **TDD 文档提审**）→ ② **等用户审核通过**后才按清单逐项走下表各任务行 | 业务对象？标准里有没有同款（新建 vs 扩展路线）？触发方式？权限边界？**TDD 审核通过了吗（未通过禁止创建元素/写代码）**？ |
| **创建新表** | ① `assets/table-templates/README.md`（选模板）→ ② 复制对应 `Tbl*.axtable.xml` → ③ `references/fields-and-edt.md`（字段）→ ④ `AxEnumTemplate` / `AxEdtTemplate`（如需新枚举/EDT）→ ⑤ `references/naming-and-elements.md` 表节 → ⑥ 交付自检清单 | 表的使用场景/业务用途？（决定 TableGroup+CacheLookup）每法人一记录还是多法人？字段来源表？ |
| **新增表字段** | ① `references/fields-and-edt.md` → ② 需新 EDT 则 `AxEdtTemplate.axedt.xml` → ③ 需新枚举则 `AxEnumTemplate.axenum.xml` | 字段是否来源于其他表？（来源表→直接复用其 EDT） |
| **新建枚举 / 向枚举加值** | ① `AxEnumTemplate.axenum.xml` / `AxEnumExtensionTemplate.axenumextension.xml` → ② `naming-and-elements.md` Base Enum 节 | 未来是否需要被其他项目扩展？（IsExtensible） |
| **新建 EDT** | ① `AxEdtTemplate.axedt.xml` → ② `fields-and-edt.md` 决策树 | 是否来源表可复用？有语义匹配的标准 EDT 可继承吗（可选，无则基础类型起步）？用作主键吗？ |
| **新建/扩展类** | ① `assets/class-templates/README.md`（按场景选）→ ② COC：`AxClassCocExtensionTemplate`；事件：`AxClassEventHandlerTemplate`；SysOperation：`AxClassSysOperationTemplate`；数据契约：`AxClassDataContractTemplate` | CoC 还是事件处理器？是否 Feature 控制？入参是否 EDT 化？ |
| **扩展标准方法/表/窗体逻辑** | ① `references/extensions.md`（CoC 决策树）→ ② `naming-and-elements.md` 扩展命名节 | CoC 是否可行？（不行才考虑事件订阅点） |
| **新建窗体** | ① `assets/form-templates/README.md`（按场景选 Pattern）→ ② 复制对应 `AxForm*.axform.xml`（参数=TableOfContents / 主数据=DetailsMaster / 单据头行=DetailsMaster+行网格 / 多记录设置=SimpleList）→ ③ `extensions.md`（窗体嵌套 CoC） | 窗体套哪个 Pattern？TitleDataSource？头行结构？配套菜单项？ |
| **窗体扩展** | ① `extensions.md`（嵌套 CoC：DS/数据字段/控件各建扩展类）→ ② `naming-and-elements.md` 扩展命名节 | 包哪个层级的方法？ |
| **新建菜单项/权限** | ① `assets/menu-templates/README.md`（类型+闭环）→ ② 复制对应模板（Display/Action/Output + **Maintain/View 成对权限**）→ ③ `AxMenuTemplate`（挂菜单） | 是 Display 还是 Action/Output？配套权限是谁？挂到哪个模块菜单的哪个子菜单组？ |
| **新建查询 / 查询扩展** | ① `assets/query-templates/README.md`（形态决策）→ ② Simple：`AxQuerySimpleTemplate`；Union：`AxQueryUnionTemplate`（字段逐一对齐）；扩展：`AxQuerySimpleExtensionTemplate` | 元数据查询还是代码动态？Union 字段对齐了吗？扩展是给标准查询加什么？ |
| **新建开发项目** | ① `assets/project-templates/README.md`（启动清单+命名）→ ② 对照 `AxProjectTemplate.rnrproj.xml` 核对设置（Model/DBSyncInBuild/CrossReferences；GUID 必须 VS 生成） | 属于哪个模型？命名（人名还是任务号）？有表结构变更吗（DBSyncInBuild）？ |
| **新建视图** | ① `assets/query-templates/README.md` 视图硬规则 → ② 复用已有查询：`AxViewQueryBasedTemplate`（首选）；内联连接：`AxViewMetadataTemplate`（显式关系三元组） | 已有 AxQuery 可复用吗？派生值可过滤吗（可计算列 vs display）？供 BI/OData 用吗？ |
| **新建集成接口** | 按项目既有集成框架的既有模式实现（框架细节属项目经验，不在本规范包）→ 表模板（Staging=Transaction 型）→ 字段规则 | 数据类型/报文结构？来源系统字段名映射？ |
| **批处理功能** | 单线程：`assets/class-templates/AxClassSysOperationTemplate.axclass.xml` → `references/frameworks.md`（Feature Management） | 需要批处理吗？是否 Feature 控制？**多线程并行不提供模板**（属实现经验，不在本规范包范围），需要时按 `references/code-quality.md` 代码放置规则自行实现 |
| **文件上传 / Excel 导入** | 无模板（属实现经验，不在本规范包范围）；按 `references/code-quality.md` 代码放置规则自行实现 | 文件类型（xlsx/csv）？逐行容错还是全有或全无？列映射与目标表？ |
| **提交/评审代码** | ① `references/devops-and-review.md` → ② 交付自检清单 | work item 编号？单 changeset 单 work item？ |
| **调试报错** | ① `references/devops-and-review.md` 调试节 | 批处理还是交互？批处理附加 Batch.exe |

> 资产→主题的反查表（知道文件名、想确认内容范围时用）：

| 资产 | 覆盖主题 |
|---|---|
| `references/naming-and-elements.md` | 命名规范、Solution/Project、表/窗体/类/EDT/枚举/标签/安全各元素准则 |
| `references/fields-and-edt.md` | 字段创建决策树、EDT 选择与新建规则、IgnoreEDTRelation 项目惯例 |
| `references/extensions.md` | CoC、事件处理器、Hookable/Wrappable/Replaceable、代码放置 |
| `references/code-quality.md` | 格式化、注释、select 语句、Do's & Don'ts、标签使用 |
| `references/frameworks.md` | 可测试性、SysExtension、Feature Management、SysOperation、SysDa |
| `references/devops-and-review.md` | Task/Changeset/check-in/回滚/Shelveset/评审/调试 |
| `references/development-workflow.md` | 接需求四阶段分析流程 + TDD 审核门禁 + DYNAMICSXREFDB 定位（SQL 全文在 `references/code-examples/xref-recipes.sql`） |
| `assets/table-templates/` | 6 个表模板 + 枚举/EDT 模板 + README 场景对照表 |
| `assets/class-templates/` | COC 扩展 / 事件处理器 / SysOperation（Contract+Service）/ 数据契约 模板 + README |
| `assets/form-templates/` | 参数（TOC）/ 主数据 / 单据头行 / 多记录设置 4 种 Pattern 模板 + README |
| `assets/menu-templates/` | 三类菜单项 + Maintain/View 成对权限 + 模块菜单模板 + README |
| `assets/query-templates/` | Simple / Union / 查询扩展 / 视图（查询引用式+内联式）模板 + README |
| `assets/project-templates/` | `.rnrproj` 骨架（17 标准文件夹 + 构建设置注释）+ README（新项目启动清单、命名惯例） |
| `scripts/` | Export-DevStandards.ps1（导出标准包）/ Init-DevStandards.ps1（初始化：列出经验库已收录项目供选号，也可录入新项目；确认是否采用 HSO 规范（否则要求自有规范文档）+ 是否用 HSO 作前缀 + Model）/ Verify-DevEnvironment.ps1（新环境就绪自检：skill 配置/sqlcmd/XREF 连通与模型收录量/PackagesLocalDirectory/repos） |

## 新建表流程（强制使用模板）

1. 按 `assets/table-templates/README.md` 的场景对照表选择模板：参数表（Parameter/EntireTable，参考 VendParameters）、单据头+行（WorksheetHeader+Transaction，参考 InventJournalTable/Trans）、主数据（Main/Found，参考 CustTable）、交易记录（Transaction/NotInTTS，参考 InventTrans）、多记录设置（Group/Found，参考 SalesPool）。
2. 复制模板 XML，替换占位符 `<HSO<XxxTable>>`、索引名、字段、标签；TableGroup 与 CacheLookup 按模板写入，偏离必须在交付说明中说明理由。
3. 保留模板内置要素：唯一主索引、字段组（含 Overview）、find/exist/validateWrite、DeveloperDocumentation、`shouldThrowExceptionOnZeroDelete`。
4. 单据行表：外键指向头表，Relation 用 Association + OnDelete Cascade。
5. 新表默认不建 Data Entity（除非功能文档要求）。

## 新增表字段流程（强制）

1. **需求澄清时先问：字段是否来源于其他表？**（写进方案，不擅自假设）。判断：该业务概念已有主表承载（销售订单号→`SalesTable.SalesId`）。
2. 有来源表：直接复用来源表字段所用的标准 EDT（如 `SalesId`），Label 可按语境覆盖。
3. 无来源表：按语义搜标准 EDT（`Amount`/`CurrencyCode`/`Name`/`RefRecId` 等）。
4. 均无匹配才新建 EDT：前缀命名、Extends 可选（有语义匹配的标准 EDT 可继承，无则基础类型起步）、Label+HelpText 必填且不同、主键用则 References 指向表。
5. 所有字段必须用 EDT（枚举用 `EnumType`）；禁止裸 StringSize 字段和语义不符的 EDT 复用。

## 交付自检清单（每次改动完成后逐项核对）

- [ ] 新对象/嵌套元素均带项目前缀；扩展命名符合 `Element.<ModelName>` / `HSO*Form_*_Extension` / `HSO*_EH` 模式
- [ ] 扩展类为 `final`；事件处理器类与扩展类分离
- [ ] 新窗体有 Form Pattern 和 Title datasource；新表有主索引、聚簇索引、字段组、DeveloperDocumentation
- [ ] 枚举 Label 与 HelpText 不同且非空；EDT 用于主键时 References 指向对应表
- [ ] 所有字段用 EDT（先标准、有来源表用来源 EDT、无才新建）；字段来源表已向用户确认
- [ ] 菜单项挂 View/Maintain 权限
- [ ] 无注释掉的死代码；方法有 XML 文档注释；代码放置位置符合规则（UI 代码留窗体，业务逻辑进类）
- [ ] 变更集只含单一 work item 的改动，注释格式正确
- [ ] TDD 已通过用户审核；实现与 TDD 元素清单一致（偏差已在 TDD 中补审）
- [ ] 项目名已向用户确认；本次所有修改项（元素清单/TDD/项目级经验/决策记录）已归入 `projects\<项目名>\`，未指定项目时已按新项目建目录

## 冲突处理

- 本 Skill 规则与用户当前项目明确说明冲突时：以用户说明为准，并向用户复述该偏离项。
- 遇规范未覆盖的决策：选择与文档精神一致的最保守方案，并在交付说明中标注。
