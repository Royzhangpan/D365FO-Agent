# d365fo-dev-kit

D365FO 开发配置的两套打包，**单仓库双目录、内容与两套 zip 一一对应**：

| 目录 | 内容 | 性质 | 安装位置 |
|---|---|---|---|
| `standards/` | d365fo-dev-standards 标准 skill（规范、模板、工作流、Export/Init/Verify 脚本） | **强制规范**，Agent 任务触发时路由加载 | `~\.codebuddy\skills\d365fo-dev-standards\` |
| `experience/` | d365fo-coding-experience 编码经验库（表方法、X++ 约定、AX2009 书摘 + code/ 示例） | **仅供参考**，与规范严格隔离 | `~\.codebuddy\knowledge\d365fo-coding-experience\` |

## 隔离原则

经验库仅作编码过程参考，不得混入规范；冲突时以规范为准。两套内容维护与分发完全平行，互不合并。

## 项目归属前置（基础规范）

任何写代码 / 改 AOT 元素之前，先向用户报出并确认当前项目名。**用户未指定项目 → 按新项目处理**：在经验库 `projects\<项目名>\` 下建 `basic/`、`business/`，并把本次**所有修改项**（元素清单、TDD、决策记录、项目级经验）归入该项目目录；未归属项目的产出不得交付。

## 新环境初始化

```powershell
# 1. 安装标准 skill（交互确认：项目名称 / 是否采用 HSO 规范 / 是否用 HSO 作前缀 / Model）
standards\scripts\Init-DevStandards.ps1            # 或 -ZipPath 指定 zip
# 2. 环境就绪自检（sqlcmd / DYNAMICSXREFDB / PackagesLocalDirectory）
standards\scripts\Verify-DevEnvironment.ps1
# 3. 安装经验库（无交互，自动备份）
experience\scripts\Init-CodingExperience.ps1
```

初始化必须逐项问用户，不得默认：

| 问题 | 回答影响 |
|---|---|
| **项目名称**（如 Bluebell） | 先列出 `knowledge\...\projects\` 下已收录的项目，输入编号直接选取；也可输入新项目名（自动标记 NEW，首次使用时创建目录）。写入「项目名称」，项目级经验归档到 `knowledge\...\projects\<项目名>\` |
| **是否采用 HSO 标准规范** | Y → 档位 `HSO`；N → 必须提供自有规范文档路径（校验存在），档位记 `External` 并以该文档为准；留空则降级 `Minimal` |
| **是否使用 HSO 作为前缀** | Y → 前缀 `HSO`；N → 由用户给出前缀（写入「对象前缀」） |

Model（代码所属 AOT 模型）单独确认，默认取项目名称；非交互模式用参数：`-ProjectName Bluebell -Model HSO -Prefix HSO -Profile HSO`；自有文档模式用 `-Profile External -StandardsDoc D:\docs\standard.md`。

## 更新流程

修改 `~\.codebuddy\` 下的源内容后：

```powershell
# 重新导出 zip（目标机离线分发用）
standards\scripts\Export-DevStandards.ps1
experience\scripts\Export-CodingExperience.ps1

# 同步到本仓库：直接把源目录重新镜像进 standards/ 与 experience/，git 提交推送
```

> 注意：源目录里的 `manifest.json` 是导出 zip 的自动产物，同步时排除，不入库。
