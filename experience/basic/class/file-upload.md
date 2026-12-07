# 文件上传 / Excel 导入（SysOperation 四件套）

> 适用前提：模板是 HSO 项目实测修正版（2026-12），原先放在规范包 `assets/class-templates/`，现移入经验库。
> 四个模板文件：`code/AxClassFileUpload{Contract,Service,UIBuilder,Controller}Template.axclass.xml`。

## 1. 四件套分工

- **场景**：功能要求"用户上传 Excel/CSV → 校验 → 落库"，带对话框参数。
- **前提/边界**：走 SysOperation 框架；**固定同步运行**，不做批处理（原因见第 4 节）。老式 RunBase 上传对话框不适用本条目。
- **经验**：

| 类 | 职责 | 关键点 |
|---|---|---|
| `HSO<Xxx>UploadContract` | 对话框参数 | `container fileUploadResult` 存 `FileUploadTemporaryStorageResult.pack()`；`[DataContractAttribute]` + `SysOperationContractProcessingAttribute` 指向 UIBuilder |
| `HSO<Xxx>UploadUIBuilder` | 在对话框里塞上传控件 | `build()` 追加 `FileUpload` 控件；`getFromDialog()` 取上传结果 pack 进契约；`postRun()` 管 OK 按钮 |
| `HSO<Xxx>UploadService` | 解析 + 逐行落库 | `process(Contract)` 内 unpack、开流、`ExcelPackage` 解析、逐行事务 |
| `HSO<Xxx>UploadController` | 入口 | `SysOperationServiceController` 子类；Action 菜单项 `ObjectType=Class` 指向它的 `main` |

- **来源**：HSO 项目实测模板修正（2026-12）
- **与规范的关系**：规范包只保留通用模板（COC / 事件处理器 / 单线程 SysOperation / 数据契约）；文件上传属具体实现经验，已移出规范包。

## 2. 上传结果传递：只走 `pack()` / `unpack()`

- **场景**：对话框里拿到的上传结果要传给 Service。
- **经验**：
  - `FileUploadTemporaryStorageResult` **不能直接做契约成员**（不可序列化），契约里只能放 `container`，用 `pack()` 打包、`unpack()` 还原；
  - UIBuilder 的 `getFromDialog()` 里要判 `!= null && getUploadStatus()` 才 pack，否则会把"未上传"当有效值传下去；
  - Service 一进来先校验两件事：契约容器非空 + `uploadStatus` 为真，两者任一失败 `error()` 后 `return`——**不校验就是空文件崩溃**。

## 3. 对话框：OK 按钮必须在上传完成前禁用

- **场景**：用户点"确定"时文件还没传完，或压根没选文件。
- **经验**：
  - `postRun()` 里 `formRun().control(formRun().controlId('CommandButton')).enabled(false)` 先禁用 OK；
  - 再给上传控件挂 `fileUpload.notifyUploadCompleted += eventhandler(this.uploadCompleted)`，回调里再启用；
  - 上传控件构造参数：`baseFileUploadStrategyClassName(classStr(FileUploadTemporaryStorageStrategy))`、`style(FileUploadStyle::MinimalWithFilename)`、`fileTypesAccepted(['.xlsx'])`（扩展名按需加）。

## 4. 固定同步运行，不要改批处理

- **场景**：想把这套上传做成批处理"防止界面卡住"。
- **前提/边界**：这是明确的反模式。
- **经验**：`FileUploadTemporaryStorageResult` 指向的是**临时存储**，批处理排队到执行时文件可能已过期，Service 侧 `unpack`/`openResult` 直接失败。要加速只能优化解析循环，不能挪到批处理。

## 5. 逐行事务与重试守卫

- **经验**：
  - 默认**逐行 `ttsbegin/ttscommit`**：单行失败只计数、不阻断整批（`errorCount++` 后继续）；若业务要求"全有或全无"，改成整体单事务 + `errorCount > 0` 时 `ttsabort` 再 `throw`；
  - `catch (Exception::Deadlock)` 与 `UpdateConflict` 重试必须带 `#RetryNum` 上限守卫，否则死循环；
  - `.NET` 属性统一 `get_Text()` / `get_Value()` 访问器风格，别用 C# 属性语法；
  - 处理完 `fileUploadResult.deleteResult()` 清临时文件；
  - 结束 `info(strFmt(...))` 汇总新增/更新/失败数，标签先建 `@HSO:` 再引用（禁止 `@SYS:xxx` 带冒号写法）。

## 6. 定制点只有两处

- `processExcelRow()`：列映射（Excel 列号 → 字段）；
- `insertOrUpdateRecord()`：落库逻辑（存在则更新 / 否则插入的判定）。

其余（弹框、上传、事务、汇总）不要改，改了就破坏模板已验证的行为。
