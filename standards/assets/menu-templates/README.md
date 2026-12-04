# 菜单项 / 菜单 / 权限模板选择指南

规则来源：FTECH03 安全节 + HSO/THK_BBG 实物标本。核心要求：**每个菜单项必须被一个权限覆盖**（Maintain/View 成对），否则标准角色无法访问。

| 场景 | 模板 | 说明 |
|---|---|---|
| 打开窗体（Display） | `AxMenuItemDisplayTemplate` | Object=窗体名；命名与目标对象同名 |
| 触发处理/批处理（Action） | `AxMenuItemActionTemplate` | Object=控制器或服务类；SysOperation 直调用 `Parameters=<ServiceClass>.<Method>` |
| 报表/单据输出（Output） | `AxMenuItemOutputTemplate` | Object=报表控制器 |
| 权限-可维护（成对①） | `AxSecurityPrivilegeMaintainTemplate` | Correct/Create/Delete/Read/Update 全 Allow |
| 权限-只读（成对②） | `AxSecurityPrivilegeViewTemplate` | 仅 Read Allow |
| 模块菜单 | `AxMenuTemplate` | 标准子菜单组：Setup / PeriodicTasks / InquiriesAndReports |

## 命名（FTECH03 + 标本惯例）

- 菜单项名 = 目标对象名（如窗体 `HSOBONIntegrationParameters` → 菜单项同名）。
- 权限名 = `<对象>Maintain` / `<对象>View`；操作类权限 = `<对象><动作>`（如 `HSOBONInboundJournalPosting` 的过账权限）。
- 模块菜单名 = `<模块领域>`（如 `HSOBONIntegration`）。

## 交付闭环（每个新窗体/类的固定配套）

1. 创建对象（窗体/类/报表）→ 2. 创建菜单项（按类型选模板）→ 3. 创建 Maintain + View 成对权限（操作类入口只进 Maintain）→ 4. 菜单项挂入模块菜单对应子菜单组 → 5. 权限在 VS 里配置到 Role（或交由实施配置）→ 6. 自检清单核对。
