# BON 集成接口（Bluebell 项目框架）

- **适用**：Bluebell 项目内新增 BON 集成接口类型（入站/出站报文的解析与落库）
- **来源**：原规范包 v2.0 中 BON 相关条目移出改写 + 用户澄清（2026-12-07：BON 集成属**项目经验**；HSO 是公司简称，不是项目名；当前项目为 Bluebell）
- **隔离**：仅 Bluebell 项目上下文使用，换项目视同不存在；公司通用规则以 `d365fo-dev-standards` 为准

## 1. 新增一个接口类型要动四类元素

| 元素 | 命名 | 约定 |
|---|---|---|
| 契约类 | `HSOBONIntegration_<类型>` / `HSOBON<类型>DataContract` | `DataMember` 与 Staging 表字段**同名一一对应**；集合成员必须 `[AifCollectionType]` |
| Staging 表 | `HSOBON<类型>Staging` | 用 Transaction 型表模板（表模板见公司规范 `assets/table-templates/`） |
| 服务类 | `HSOBON<类型>Service` | 继承 `HSOBONIntegrationServiceBase`，挂 `HSOBONIntegrationAttribute` 声明类型标识 |
| 注册入口 | `HSOBONIntegrationService` | 在入口类中加一个方法做派发；集合参数必须 `[AifCollectionType]` |

## 2. 已实现的接口类型（照抄蓝本）

对 `HSOBONIntegrationServiceBase.processRequest` 做 XREF INBOUND 反查，精确得到 5 个实现方法：

`InventoryAdjustment`、`InventoryTransfer`、`PurchaseInvoice`、`SalesInvoice`、`SalesPayment`

新增前先挑方向最近似的一个整体对照，别从零设计。

## 3. 配套对象惯例

- **枚举**：`HSOBONIntegrationType` 是"固定核心值显式编号 + `IsExtensible=true`"模式，新类型走**枚举扩展**追加；**已发布值禁止删除**（存量 Value 5 缺号就是教训），废弃时 Label 标注 `(not in use)`。
- **EDT**：`HSOBONBatchId` / `HSOBONRecordId` / `HSOBONAccountingSet` 无 `Extends`，按 2026-12-03 的公司规则（新 EDT 不强制 Extends）属正常做法，无需整改。
- **查询/视图**：`HSOBONIntegrationStagingQuery`（Union，5 张 Staging 表，字段逐一对齐）、`HSOBONIntegrationStagingView`（查询引用式视图，复用上述 Union 查询）。
- **参数与映射**：`HSOBONIntegrationParameters`（TableOfContents 参数窗体）、`HSOBONInterfaceMappingTable`（Simple List 多记录设置）。
- **菜单/权限**：菜单项名 = 目标对象名（如 `HSOBONIntegrationParameters`）；权限成对 `<对象>Maintain` / `<对象>View`，操作类权限 `<对象><动作>`；模块菜单 `HSOBONIntegration`。

## 4. 与公司规范的分界

公司规范只约束通用部分：用什么表/字段/EDT/枚举/类模板、命名前缀加在对象上而非内部元素、业务逻辑进类不进窗体。**BON 的类族结构、Attribute 绑定、入口类注册方式都是 Bluebell 项目框架的约定**，不是公司级规则，不要写进规范包或当作跨项目标准。
