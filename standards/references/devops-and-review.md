# DevOps、Check-in、评审与调试

## Task Work Item（Azure DevOps，TFVC）
- 开发只用 Task 类型，必须是 Extension 的子项；Task 命名：`[F|R|I]DD###_<3位序号> - <标题>`（例：`FDD001_001 - Sales order completion`）。
- 开始开发前 Task 状态须为 Active 并指派给自己；每日更新完成百分比。
- 所有沟通记录写进 Task 的 Discussion 区（替代邮件）；开发全程不得接受未经 SA/TA 批准的需求偏离。
- 完成后指派给 TA 做 code review；提交评审前所有 changeset 必须 check-in。
- Task Closed 后不再重开；后续修改在所属 Extension 下新建 Task。

## Descriptor 变更
- Descriptor（模型参数）改动**单独** check-in，关联两个 work item（Extension: "Source control maintenance" + Task: "HSO Descriptor"，如由需求触发还要关联触发项）。
- check-in 时按策略提示覆写并注明原因。

## Check-in（Changeset）
- 格式：`<Work item id>:<完整 work item 标题>: <变更内容描述>`（例：`2:FDD001_001 - Sales order completion: added the fields related to the functionality`）。
- 每个 changeset 只含**一个** work item 的改动（混入多个将被 TA 回滚）。
- check-in 条件：编译零错误零警告 + BP 通过 + 功能完整（或完整的一个部分）；未完成代码用 shelveset 备份。
- 尽量频繁 check-in（如每天晚上一次）；每日至少一次 Get Latest，开发前必须先 Get Latest。
- 冲突用 Merge Tool 手工解决（默认禁用自动解决）；分析左侧（仓库变更）并把右侧本地改动合入下方最终版。

## 回滚
- 整个 changeset 回滚：History → 选中 changeset → Rollback → 按 check-in 规则重新提交。

## Shelveset
- 未完成代码备份/共享：Shelve（不勾 Preserve pending change locally 可清空本地切任务）；Unshelve 找回；Delete Shelveset 不可恢复，慎用。

## 代码评审
- 每个 changeset 都要 TA 评审（BP 合规 + 改动一致性）。
- 方式一：shelveset 评审（评审者 unshelve/比较后替换 shelveset，开发者合并后正式 check-in）。
- 方式二：changeset 行内评论（开发者修改后提新 changeset 并把评论标 Resolved）。
- BP 无法修复的偏差必须书面记录（BP deviations 模板）并告知 TA。

## 调试
- 附加进程：Debug → Attach to Process → `iisexpress.exe`；批处理代码附加 `Batch.exe`。
- 符号未加载：Debug → Windows → Modules → 按 netmodule 过滤 → 全选 → Load。
- 无需打开 AX 实例：设 Startup Project（项目属性设 Startup Object Type/Object、Company、Partition）直接 F5。
- 定位异常源头：Debug → Windows → Exception Settings → CLR Exceptions 添加并勾选 `Microsoft.Dynamics.Ax.Xpp.ErrorException`。
- 常见问题：Get Latest 报 Access Denied → 停掉 IIS/IIS Express/Batch/xppcAgent 服务后重试，或 Get Specific Version 覆盖本地；资源监视器查文件占用进程。调试前必须先加载 D365FO 项目（否则 Source not found）。
- iisexpress.exe 不在进程列表 → Dynamics 365 菜单 → Restart IIS Express。

## Check-in 前的强制动作
1. Get Latest → 2. 构建（0 错 0 警）→ 3. BP 检查 → 4. 确认 changeset 只含一个 work item → 5. 按 `<id>:<标题>:<描述>` 写注释 → 6. 关联 work item 提交。
