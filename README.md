# d365fo-dev-kit

D365FO 开发配置的两套打包，**单仓库双目录、内容与两套 zip 一一对应**：

| 目录 | 内容 | 性质 | 安装位置 |
|---|---|---|---|
| `standards/` | d365fo-dev-standards 标准 skill（规范、模板、工作流、Export/Init/Verify 脚本） | **强制规范**，Agent 任务触发时路由加载 | `~\.codebuddy\skills\d365fo-dev-standards\` |
| `experience/` | d365fo-coding-experience 编码经验库（表方法、X++ 约定、AX2009 书摘 + code/ 示例） | **仅供参考**，与规范严格隔离 | `~\.codebuddy\knowledge\d365fo-coding-experience\` |

## 隔离原则

经验库仅作编码过程参考，不得混入规范；冲突时以规范为准。两套内容维护与分发完全平行，互不合并。

## 新环境初始化

```powershell
# 1. 安装标准 skill（交互确认 Model 与规范档位）
standards\scripts\Init-DevStandards.ps1            # 或 -ZipPath 指定 zip
# 2. 环境就绪自检（sqlcmd / DYNAMICSXREFDB / PackagesLocalDirectory）
standards\scripts\Verify-DevEnvironment.ps1
# 3. 安装经验库（无交互，自动备份）
experience\scripts\Init-CodingExperience.ps1
```

## 更新流程

修改 `~\.codebuddy\` 下的源内容后：

```powershell
# 重新导出 zip（目标机离线分发用）
standards\scripts\Export-DevStandards.ps1
experience\scripts\Export-CodingExperience.ps1

# 同步到本仓库：直接把源目录重新镜像进 standards/ 与 experience/，git 提交推送
```

> 注意：源目录里的 `manifest.json` 是导出 zip 的自动产物，同步时排除，不入库。
