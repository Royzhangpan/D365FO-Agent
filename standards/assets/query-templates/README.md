# 查询模板选择指南

规则来源：FTECH03 + HSO/THK_BBG 实物标本。核心要求：固定取数用 AxQuery 元数据（可维护、BP 友好），禁止在代码里随意拼 QueryBuildDataSource 替代元数据查询；动态过滤在代码层 clone 后追加（SysDa/SysQuery）。

| 场景 | 模板 | 标本 |
|---|---|---|
| 单表固定取数（报表/工作流/lookup 数据源） | `AxQuerySimpleTemplate` | THK_VendPaymentReqWFDocuemnt |
| 多张同构表联合（Staging 扫表等） | `AxQueryUnionTemplate` | HSOBONIntegrationStagingQuery |
| 给标准查询加字段/范围 | `AxQuerySimpleExtensionTemplate` | TrvWorkflowExpHeader.THK_BBG |
| 视图：复用已有 AxQuery（首选） | `AxViewQueryBasedTemplate` | HSOBONIntegrationStagingView |
| 视图：内联多表连接 | `AxViewMetadataTemplate` | THK_CrossAccessUserListLineView |

## 视图硬规则

1. **构建方式**：能复用已有 AxQuery 就用 `<Query>` 引用（视图随查询自动更新，HSO 模式）；否则 `<ViewMetadata>` 内联数据源（THK 模式），关系必须显式三元组（`Field`/`JoinDataSource`/`RelatedField`），不依赖表级关系。
2. **只读红线**：视图无写路径，`SubscriberAccessLevel Read Allow` 开放 BI/OData；写逻辑回表/类。
3. **字段命名**：语境语义不同的源字段重命名（`RecId→StagingRecId`）；绑定用 `AxViewFieldBound`。
4. **派生值**：可过滤/可索引的派生列用可计算列（`AxViewFieldComputed` + `server str` 静态方法拼 SQL 片段，建议 VS 内核对）；仅显示用途才用 display 方法。
5. 字段组照抄 5 个 Auto 组；BI 场景按需加 `Indexes`；优先复用标准视图，自建视图仅限报表/BI/接口确有需要。

## 硬规则

1. **Union 查询**：`QueryType=Union`；每个 RootDS 必须显式字段列表且数量、顺序完全一致；新表加入时字段插到同一位置（HSO Staging 联合字段顺序：BatchId/CreatedDateTime/DataType/Infolog/IntegrationType/RecId/RecordId/Status/LogId）。
2. **字段策略**：一般查询可 `DynamicFields Yes`；Union 与对外暴露（BI/OData）的查询用显式字段列表（性能 + 结构对齐）。
3. **范围**：固定语义的硬编码范围（如排除已处理状态）可写在元数据；易变条件放代码。
4. **查询扩展**：文件名 `原查询.<Model>.xml`；加字段用 `<Fields><AxQueryExtensionQueryDataSourceField><Parent>DS 名</Parent>...`；范围/属性修改用 `<RangeModifications>` / `<PropertyModifications>`（建议 VS 查询扩展设计器操作）；**禁止空壳扩展**（参考反面教材 `PurchReqDocument.THK_BBG`——所有修改节为空，应删除）。
5. **查询代码**：`[Query] classDeclaration extends QueryRun` 保持空体；逻辑写在调用方类，不写在查询类里。
