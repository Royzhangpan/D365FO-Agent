# D365FO 编码经验库（隔离容器）

> **隔离声明**：本目录是个人编码经验的参考知识库，与 `skills/d365fo-dev-standards` 开发体系完全隔离。
> 经验条目不是规范、不进标准包、不参与 Export/Init 分发。

## 使用规则（Agent 必读）

1. **只参考，不当规范**：编码过程中可查阅本库寻找类似场景的处理经验，但引用时只能说"经验库中有类似案例"，**不得当作规则依据或强制要求**。
2. **冲突裁决**：经验与开发体系规范冲突时，一律以规范为准；若经验确实更优，向用户提出"是否升级为规范"，经用户同意后改规范文件，而不是直接套用经验。
3. **不回写**：本库内容不得被复制进 skill 的任何文件（SKILL.md / references / assets）。
4. **标注前提**：经验条目必须带适用场景与前提条件，避免过度泛化。
5. **代码外置**：所有代码示例放 `code/` 子目录（一例一文件），条目内只留文件名指针与要点——需要写代码时才读对应文件，减少上下文 token 占用。

## 条目格式

每个主题一个文件（`<topic>.md`），条目格式：

```markdown
## <经验标题>
- **场景**：<什么时候适用>
- **前提/边界**：<不适用的情况>
- **经验**：<具体做法/坑/结论>
- **来源**：用户口述，<日期>
- **与规范的关系**：不冲突 / 需留意（一句话）
```

## 分发（自包含，与标准包平行）

- **导出**：`scripts\Export-CodingExperience.ps1` → 桌面 `d365fo-coding-experience_<日期>.zip`（含自身脚本与 manifest）
- **安装**：目标机运行 `scripts\Init-CodingExperience.ps1 -ZipPath <zip>` → 装到 `~\.codebuddy\knowledge\d365fo-coding-experience\`（旧版自动备份；README 若缺隔离声明会自动补写）
- **隔离不变**：分发只复制本库文件，永远不会与 `d365fo-dev-standards` 标准包合并；目标机上的 Agent 依然按本 README 的隔离规则使用本库
- Init 无交互确认——本库不含强制规则，无需档位/Model 配置

## 主题文件索引

| 文件 | 主题 |
|---|---|
| `table-methods.md` | 常用表方法（用户口述：find / exist / 外键表名方法 / InitFrom / 标准方法职责分工） |
| `xpp-conventions.md` | X++ 编码约定（参数下划线前缀等） |
| `book-ax2009-tables.md` | 《AX 2009 企业开发指南》第 3 章表经验摘录（13 节：同步/属性/缓存/表变量/字段组/RecId/跨公司/索引/表方法/关联/临时表/Map/视图；AX2009 版本差异已标注） |

### code/ 代码文件索引
- `table-find.xpp` / `table-exist.xpp` / `table-fk-method.xpp` / `table-initfrom.xpp`：用户口述表方法样板
- `xpp-book-syn-table.xpp`：逐表 DB 同步
- `xpp-book-cache.xpp`：缓存命中条件 + forupdate
- `xpp-book-buffer-semantics.xpp`：表变量引用/data()/buf2buf()/临时表数据区
- `xpp-book-company.xpp`：changeCompany / crossCompany
- `xpp-book-table-methods.xpp`：覆盖系统表方法 + 书本版 find/exist
- `xpp-book-temporary.xpp`：setTmp / doInsert / TTS / 传址
