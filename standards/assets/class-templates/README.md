# 类模板选择指南

| 场景 | 模板 | 命名（默认前缀 HSO） |
|---|---|---|
| 扩展标准表/类/窗体方法（COC） | `AxClassCocExtensionTemplate.axclass.xml` | 表：`HSO<表名>Table_Extension`；类：`HSO<类名>Class_Extension`；窗体：`HSO<窗体名>Form_Extension`；窗体数据源：`HSO<窗体名>Form_<DS>DS_Extension`；窗体控件：`HSO<窗体名>Form_<控件>Control_Extension`；数据字段：`HSO<窗体名>Form_<DS>DS_<字段>Fld_Extension` |
| 订阅标准委托/事件（CoC 不可行时才用） | `AxClassEventHandlerTemplate.axclass.xml` | `HSO<原对象><Type>_EH`，独立成类，不与扩展类混放 |
| SysOperation 批处理功能 | `AxClassSysOperationTemplate.axclass.xml`（含 Service + Contract 双骨架） | 契约：`HSO<Xxx>Contract`；服务：`HSO<Xxx>Service`（extends SysOperationServiceBase） |
| **多线程批处理** | `AxClassMultiThreadBatchServiceTemplate` + `AxClassMultiThreadBatchControllerTemplate` + `AxClassMultiThreadBatchContractTemplate`（三件套，已修正常见错误版模板的 5 处缺陷） | `HSO<Xxx>BatchService` / `HSO<Xxx>BatchController` / `HSO<Xxx>BatchContract`；关键：分组 RecId 经 `parmRecordRecIds` 挂任务实例、批处理判断用 `this.batchInfo()`、标签先建 `@HSO:` |
| **文件上传 / Excel 导入** | `AxClassFileUploadServiceTemplate` + `AxClassFileUploadUIBuilderTemplate` + `AxClassFileUploadContractTemplate` + `AxClassFileUploadControllerTemplate`（四件套，已修正 9 处缺陷） | `HSO<Xxx>UploadService/UploadUIBuilder/UploadContract/UploadController`；关键：容器存 `FileUploadTemporaryStorageResult.pack()`、逐行事务 + 重试守卫、OK 按钮上传完成前禁用、固定同步运行（临时文件有时效不宜批处理） |
| 数据契约（服务/集成的 JSON 入参） | `AxClassDataContractTemplate.axclass.xml` | `HSO<Xxx>DataContract`；集合成员必须 `[AifCollectionType]` |
| BON 集成新增接口类型 | 按 HSO 模型既有模式：契约类（DataMember 与 Staging 字段同名）→ Staging 表（Transaction 型模板）→ 服务类继承 `HSOBONIntegrationServiceBase` + 挂 `HSOBONIntegrationAttribute` → `HSOBONIntegrationService` 加入口方法 | `HSOBONIntegration_<类型>` / `HSOBON<类型>DataContract` / `HSOBON<类型>Staging` |

## 使用规则

1. 复制模板 → 替换 `<>` 占位符 → 落盘到目标模型 `AxClass/` 目录。
2. COC：签名完全一致、默认值不写进签名、`next` 必须调用；仅包装 regular 类方法（扩展类方法不可再被包装）。
3. 事件处理器仅响应标准委托/元数据事件；`PreHandlerFor`/`PostHandlerFor` 禁止；与扩展类分离。
4. SysOperation 契约类字段可序列化、`[DataMemberAttribute]` 全标注；服务方法 `[SysEntryPointAttribute(true)]`。
5. 业务逻辑进类不进窗体/表（代码放置规则）；方法有 XML 文档注释；常量用 `const` 不用宏。
6. 交付自检走 SKILL.md 清单。
