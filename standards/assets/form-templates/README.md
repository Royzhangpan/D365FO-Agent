# 窗体模板选择指南

新建窗体必须套标准 Pattern（FTECH03 强制：新窗体必须有 Form Pattern 和 Title datasource；窗体代码保持最少，只放当前窗体专属 UI 逻辑，业务逻辑进类）。

| 场景 | 模板 | Pattern | 参考标准窗体 / HSO 标本 |
|---|---|---|---|
| 模块参数 | `AxFormTocParametersTemplate.axform.xml` | TableOfContents 1.1 | VendParameters / HSOBONIntegrationParameters |
| 主数据维护 | `AxFormDetailsMasterTemplate.axform.xml` | Details Master | VendTable |
| 单据（头+行） | `AxFormJournalHeaderLinesTemplate.axform.xml` | Details Master（行网格在 FastTab） | InventJournalCount |
| 多记录设置/分组 | `AxFormSimpleListTemplate.axform.xml` | Simple List 1.1 | SalesPool / HSOBONInterfaceMappingTable |

## 通用规则

1. 复制模板 → 替换占位符（窗体名、DS 名、表名、标签 `@HSO:` 先建后引）→ 落盘 `AxForm/`。
2. **代码放置**：窗体代码写在数据源/数据源字段层，不写控件层（lookup 覆写等少数控件方法除外）；跨窗体逻辑进类/扩展类。
3. **网格列一律绑 EDT 字段**，获得自动格式化/查找；控件命名 `<DS>_<字段>`（参照 HSO 标本）。
4. 参数表单 DS：`AllowCreate No` + `AllowDelete No`；参数记录的存在性由表层 ensure/find 保证（表模板已含 find）。
5. Simple List：QuickFilter 控件 `targetControlName` 指向网格控件名；非唯一索引字段排序。
6. Details Master：必须设 `TitleDataSource`；NavigationList 网格放键字段与状态字段。
7. 新窗体需配套：Display 菜单项（View+Maintain 权限）+ 必要时 Action 菜单项。
8. VS 侧动作：刷新 → 构建 → Form Pattern 检查器核对（C 档流程：我给结构，你在 VS 里跑 Pattern 校验）。
