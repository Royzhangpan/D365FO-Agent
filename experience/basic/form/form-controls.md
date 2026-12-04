# 窗体控件与 Grid 交互

- **适用**：AX 2009 窗体控件层（Grid / 按钮 / 分割条 / 模式窗体 / 进度条）
- **来源**：《AX 2009 企业开发指南》第 7 章 7.5.1、7.5.2、7.5.12–7.5.15（书页 338–344、373–382）
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

Grid 要支持多选后批量处理、按状态给行上色、屏蔽某列排序、做主子分割窗体、把窗体变模态、给出耗时操作进度。

## 控件清单（书表 7-5，选型速查）

| 控件 | 系统类 | 要点 |
|---|---|---|
| `StringEdit` / `IntEdit` / `Int64Edit` / `RealEdit` / `DateEdit` / `DateTimeEdit` / `TimeEdit` / `GuidEdit` | `Form*Control` | 绑字段自动带 EDT 行为 |
| `CheckBox` | `FormCheckBoxControl` | 绑定 NoYes 枚举字段自动生成 |
| `ComboBox` | `FormComboBoxControl` | 绑定枚举自动多值 |
| `Grid` | `FormGridControl` | `Width/Height` 设 `Column width/height` 可随窗体拉伸 |
| `Group` | `FormGroupControl` | 布局容器，`FrameType` 控制边框 |
| `Tab` / `TabPage` | `FormTabControl` | 分页；懒加载逻辑写 `tabChanged` |
| `Button` / `CommandButton` | `FormButtonControl` / `FormCommandButtonControl` | 后者用 `Command` 属性（确定/取消/新建/删除…） |
| `MenuButton` / `MenuItemButton` | `FormFunctionButtonControl` / `FormMenuItemButtonControl` | 拖菜单项自动生成；可见性在 `clicked` 里控制 |
| `Window` | `FormWindowControl` | 显示图片（见 `form-images.md`） |
| `Tree` | `FormTreeControl` | 见 `form-tree.md` |
| `HTML` / `ActiveX` / `Progress` / `ListBox` / `ListView` | 同前缀 | `Progress` 不要直接用，见下 |

系统类命名规律：`Form<控件>Control`；运行时动态创建用 `FormBuild<控件>Control`。

## Grid 三个常用能力（书 7.5.2）

### 1. 取多选行

```xpp
// 按钮 MultiSelect = Yes，表示该按钮作用于所有选中行
CustTable m_custTable;
for (m_custTable = CustTable_ds.getFirst(true) ? CustTable_ds.getFirst(true) : CustTable;
     m_custTable;
     m_custTable = CustTable_ds.getNext())
{
    // 处理
}
```

- `getFirst(true)`：取**第一条被选中**行；无选中返回空 → 回退到当前行 `CustTable`（数据源变量）。
- 循环必须用 `getNext()`，不能用 `while select`。
- 更直观的写法：`MultiSelectionHelper::createFromCaller(element)` 后 `getFirst()/getNext()`。

用 MultiSelect 按钮的痛点：Ctrl/Shift 逐行选在跨单据场景（如从两张销售订单挑行）不可接受 → 改用下面的勾选列。

### 2. 虚拟勾选列（不落库的"选择"列）

思路：用 `Map` 存已勾选的 `RecId`，数据源 `edit` 方法读写这个 Map，画面上看起来就是一列复选框。

```xpp
// classDeclaration
Map g_marked;

// 数据源/窗体 init
g_marked = new Map(Types::Int64, Types::String);

// 数据源 edit 方法（拖入 Grid）
edit boolean AXD_editMark(boolean _set, SalesLine _salesLine, boolean _mark)
{
    if (_set)
    {
        if (!_mark)
            g_marked.remove(_salesLine.RecId);
        else
            g_marked.insert(_salesLine.RecId, _salesLine.ItemId);
    }
    return g_marked.exists(_salesLine.RecId);
}
```

优点：不动数据库字段（多用户并发不改表结构）、勾选状态与会话绑定。取选中集合遍历 `MapEnumerator`，再用 `SalesLine::findRecId(mapEnum.currentKey())` 定位。

### 3. 行颜色 / 屏蔽排序

```xpp
public void displayOption(Common _record, FormRowDisplayOption _options)
{
    SalesLine m_salesLine = _record;
    if (m_salesLine.SalesType == SalesType::Item)
        _options.backColor(WinAPI::RGB2int(#RED));       // 宏先 #define
    else
        _options.backColor(WinAPI::RGB2int(#LIGHTGRAY));
    super(_record, _options);
}
```

- 只上色某几个控件：`_options.affectedElementsByControl(ctrl_ItemId.id(), ctrl_ItemName.id())`（控件需 `AutoDeclaration=Yes`）。
- 系统默认点 Grid 列头按该字段排序，大数据量表排序很慢 → 覆盖该字段控件的 `sort()` 返回 `false` 屏蔽。

## 窗体布局与模式（书 7.5.12–7.5.13）

- **主子分割**：用 `SysFormSplitter_Y` 类 + 分割条控件，让用户拖动调整上下区域高度。
- **模式窗体**：`Design.WindowType = Popup` 即可，子窗体就不会藏到主窗体后面（典型事故：生产订单"估计"窗体被遮住，用户以为主窗体关不掉）。
- 运行中的对话框变模态：`dialog.dialogForm().buildDesign().windowType(FormWindowType::Popup);`

## 全局窗体行为改造（书 7.5.14）

AX 所有窗体都继承 `SysSetupFormRun`，改它的 `run()` 会作用于**每一个窗体**（含编译窗口等 MorphX 窗口）——慎用。

书例：按公司账套换背景色区分环境

```xpp
public void run()
{
    #define.BLUE(0, 0, 255)
    #define.GREEN(0, 128, 0)
    #define.RED(255, 100, 100)
    super();
    this.design().colorScheme(FormColorScheme::RGB);
    switch (appl.company().ext())
    {
        case "ceu" : this.design().backgroundColor(WinAPI::RGB2int(#BLUE));  break;
        case "coc" : this.design().backgroundColor(WinAPI::RGB2int(#GREEN)); break;
        ...
    }
}
```

书评：**颜色别硬编码**，应做成系统参数让实施/管理员配置；同样机制也能在 `new()` 里动态建控件、访问数据源。

## 进度条（书 7.5.15）

最佳实践：**不用 Progress 控件，用 `SysOperationProgress`**。

```xpp
#AviFiles
SysOperationProgress progress = SysOperationProgress::newGeneral(#AviUpdate, "测试进度", 30000);
for (i = 1; i <= 30000; i++)
{
    progress.setText(strfmt("已完成：%1%", i / 30000 * 100));
    progress.incCount(1);
}
```

- `newGeneral(动画, 标题, 总数)`；或用 `setAnimation/setCaption/setTotal` 分步设。
- 默认 3 秒刷新一次界面，要立刻刷新调 `progress.update(true)`。
- 多级进度（总体 + 每个单据）：`SysOperationProgress::newMultiBar(2, #AviUpdate, "标题")` + `setTotal(30, 1)/setTotal(30, 2)` + `setCount(i, 1)/setCount(j, 2)`。

## 代码

`code/xpp-book-form-grid.xpp`（多选、虚拟勾选列、行颜色、屏蔽排序、进度条）
