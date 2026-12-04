# 开发项目模板指南

规则来源：`source/repos/` 下 100+ 实际项目 + `HSO_Roy_BONInterface_20261105.rnrproj` 实物标本。

## 新项目启动清单

1. **建 Solution**（VS → New Project → Dynamics 365 Unified Operations 项目），命名见下节；默认目录 `C:\Users\<用户>\source\repos\<SolutionName>\<SolutionName>`。
2. **项目属性核对**（对照 `AxProjectTemplate.rnrproj.xml`）：
   - `Model` = 目标模型（HSO / THK_BBG…）；**一个项目只属于一个模型**
   - `DBSyncInBuild` = True（有新表/表结构变更时必须；Debug 配置）
   - `GenerateCrossReferences` = True
   - `RunAppCheckerRules` = False（现状；正式交付建议临时打开跑一轮 App Checker）
   - `Partition` = initial；`StartupType` 按需（Class/Form）
3. **标签文件**：先建 `AxLabelFile`（`<Prefix>_en-US` + `<Prefix>_zh-Hant` 成对），再引用 `@Prefix:` 标签。
4. **元素入项目**：全部通过 AOT/Dynamics 菜单的 Add to project 加入（VS 自动写 Content 条目与文件夹），不要手改 `.rnrproj` 的 ItemGroup。
5. **元素归属速查**：新表/扩展→Tables/Table Extensions；类→Classes（含 `_Extension`、`_EH`）；菜单项→Action/Display Menu Items；安全→Security Privileges（**注意：现有项目模板没有这个文件夹，新项目加元素时 VS 会自动补**）；查询→Simple Queries；视图→Views；服务→Service+Service Groups。
6. **收尾自检**：Full Build 过（DBSync 警告清零）→ App Checker 无 Error → 权限覆盖检查（每个菜单项有 Maintain/View）→ 签入（.sln/.rnrproj/.vspscc 都要签入，bin/obj 不签）。

## 命名（实际惯例）

- Solution/Project 同名：`<模型>_<人名或任务号>_<特性>_<YYYYMMDD>`
  - HSO 系：`HSO_Roy_BONInterface_20261105`
  - THK 系：`THK_7466_BBGUAT053_20250410`（模型_任务号_环境/分支代码_日期）
- 一个 Solution 可并列多个项目（如 `THK_Roy_AddDatEntity_20261120` 与主项目共存），用于同期搭车的小改动。
- 文档原规定 `<Prefix>_FDD###_PascalCaseName` 保留为**交付归档命名**（签入正式分支/关联 work item 时按 FDD 号改名或建正式项目）。

## `.rnrproj` 骨架说明

模板 `AxProjectTemplate.rnrproj.xml` 提供标准 Folder 集合 + 每类元素一条注释示例。**注意：`ProjectGuid` 不能复制沿用，必须在 VS 里新建项目自动生成**（GUID 冲突会导致 SCC/构建异常），所以实际操作是"VS 新建项目 → 核对设置与 Folder 清单"，模板用于核对而不是直接复制。
