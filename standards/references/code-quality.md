# 代码质量：格式化、注释、查询、标签、安全、Do's & Don'ts

## 代码放置（Code Placement）
- 窗体代码保持最少，只放**当前窗体专属的 UI 逻辑**；窗体代码写在数据源/数据源字段层，**不写控件层**。
- 表层代码严格限于表自身相关逻辑（find/exist/validate 等）。
- 业务逻辑一律写类，尤其是跨多表或复杂处理；与某表严格相关且简单时才放表。

## 格式化
- 缩进 4 空格（一个 Tab）。
- 不要滥用空格对齐（声明变量不对齐、运算符周围不刻意加空格）。
- 局部变量 camelCase；引用 AOT 元素用 PascalCase；**方法参数一律 `_` 下划线前缀（无例外）**——方法体内以此区分参数与局部变量；局部变量不带下划线。评审时参数无下划线即打回（2026-12-03 用户确认升级为硬规则）。
- 变量声明靠近使用处（方法很短时可集中在开头）。
- 每个语句块（含单行 if）都要加大括号；开括号放下一行行首，闭括号对齐。
- 方法结尾无空行；块间最多一个空行；**删除注释掉的代码**（不留死代码）。
- 方法保持小而专一，大方法拆分；重复代码块提取为方法/类。
- 连续 if 改用 switch。

## Select 语句
- 单语句内 join 优于嵌套 select（减少数据库往返）。
- 用 sum()/count() 等聚合，不用嵌套 while select 循环统计。
- 批量操作用 `update_recordset`/`delete_from` 优于 while select；按需使用 `skipDataMethods()`/`skipDeleteActions()`/`skipDatabaseLog()`。
- 尽量写字段列表限制返回列，但注意后续加代码的字段遗漏风险。
- 格式：join（含 exists join/notexists join）与 select 关键字对齐；关系运算符（==）可垂直对齐；变量 camelCase、字段 PascalCase。

## Do's & Don'ts
- EDT 优先于基本类型（代码变量与表字段均如此）。
- 已有方法加新输入参数必须给默认值。
- **先查已有实现，避免重写标准方法**（能调用标准方法就不要复制其逻辑）。
- 代码必须写成可扩展的形态。

## 注释
- 代码应尽量自文档化：清晰命名、短方法。
- 每个方法必须有 XML 文档注释（`/// <summary>`）；补充细节用 `<remarks>`。
- 行内注释最少化；注释过长说明方法该拆分。
- 不写署名/FDD 号等杂注（避免污染代码）；如确需追踪，放 `<remarks>` 节点。

## 标签使用
- 代码中用标签字面量而非硬编码文本；描述性标签格式 `HSO_FDD001_功能名`。
- 标签不以句点结尾；Label 与 HelpText 必须不同；核对翻译。

## 安全最低要求
- Display 菜单项：View + Maintain 权限；Action/Output 菜单项：Maintain 权限。
- 权限命名：`<MenuItemName>View` / `<MenuItemName>Maintain`。
