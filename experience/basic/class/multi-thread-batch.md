# 多线程批处理（SysOperation 三件套）

> 适用前提：模板是 HSO 项目实测修正版（2026-12），原先放在规范包 `assets/class-templates/`，现移入经验库。
> 三个模板文件：`code/AxClassMultiThreadBatch{Contract,Service,Controller}Template.axclass.xml`。

## 1. 三件套分工

- **场景**：大数据量批处理要并行跑（每线程处理一批记录）。
- **前提/边界**：**多线程只在批处理模式（勾 Batch / 异步）生效**；同步模式下就是单线程全量跑。并行度还受批处理服务器组线程数限制，不是设成 8 就一定有 8 条线程。
- **经验**：

| 类 | 职责 | 关键点 |
|---|---|---|
| `HSO<Xxx>BatchContract` | 对话框参数 | `[DataContractAttribute]` + `implements SysOperationInitializable`（`initialize()` 给默认值）；`batchSize` = 每线程记录数（默认 100） |
| `HSO<Xxx>BatchService` | 拆任务 + 干活 | `extends SysOperationServiceBase`；`parmRecordRecIds` + `createBatchTasks` + `processRecordGroup` + `buildRecordRecIdList` |
| `HSO<Xxx>BatchController` | 入口 | `SysOperationServiceController` 子类，`new()` 里 `classStr(服务)` + `methodStr(服务, process)`；**自身不拆任务**，拆任务在 Service |

- **来源**：HSO 项目实测模板修正（2026-12）
- **与规范的关系**：规范包只保留通用模板（COC / 事件处理器 / 单线程 SysOperation / 数据契约）；多线程拆任务是具体实现经验，已移出规范包。

## 2. 核心机制：分组数据必须挂到任务实例上

- **场景**：给每个并行任务分配它要处理的那批记录。
- **经验**：
  - 记录 RecId 收集成 `List(Types::Int64)`，按 `batchSize` 切组；
  - **每组数据通过 `taskService.parmRecordRecIds(group)` 挂到新建的 Service 实例上**，随任务一起序列化到批处理执行端——绝不能只把组数据放局部变量或共享成员，否则执行端拿到的是空 List，任务"成功"但一条没处理；
  - 一个组 = 一个 `BatchRuntimeTask`（`batchHeader.addRuntimeTask(...)`）。

## 3. 枚举器只能消费一次

- **场景**：`while (le.moveNext())` 里攒组、组满提交。
- **经验**：
  - 枚举器（`ListIterator`）**只能遍历一遍**：攒满 `batchSize` 就立刻建任务并**新建一个空组**继续，遍历结束后**补交尾组**（不满 batchSize 的那组）——漏了尾组就是"最后几十条永远不处理"这种偶发问题；
  - 不要在同一方法里再 `moveNext` 回扫，也不要用 `List` 索引反复 `elements()` 遍历。

## 4. 批处理判断用 `this.batchInfo()`

- **场景**：Service 里要区分"批处理/异步"与"同步直跑"。
- **经验**：判断写 `this.batchInfo() != null`（框架方法），据此决定走 `createBatchTasks()` 拆分还是单线程全量；不要自己用 `isInBatch()` 之类的自造判断，也不要靠 `BatchHeader::getCurrentBatchHeader()` 判空。

## 5. 三个易错点

1. **标签**：`@HSO:` 先在标签文件创建再引用；禁止 `@SYS:xxx` 带冒号、禁止 `literalStr("@SYS:...")`。
2. **重试**：`processRecordGroup()` 里 `#OCCRetryCount` + `catch (Exception::Deadlock/UpdateConflict)` 重试守卫，`UpdateConflict` 只在 `appl.ttsLevel() == 0` 时 `retry`。
3. **契约默认值**：走 `SysOperationInitializable.initialize()`（方法名不是 `initParmDefault`），且仅在用户无 SysLastValue 保存值时才调用。

## 6. 定制点

- `buildRecordRecIdList()`：换成业务表查询（返回待处理 RecId 的 `List`）；
- `processRecordGroup()`：内部 TODO 换业务逻辑（该组内逐条处理）。
