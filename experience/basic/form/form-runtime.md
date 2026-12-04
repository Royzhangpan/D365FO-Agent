# 运行时窗体与运行时控件（含对话框）

- **适用**：AX 2009 用代码开关窗体、运行时加控件/挂方法、RunBase 对话框与窗体对话框
- **来源**：《AX 2009 企业开发指南》第 7 章 7.5.7–7.5.11（书页 365–379）
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

要在代码里打开/动态构建窗体、要在不复制窗体的情况下给某窗体加控件或改行为、要做一个复杂到 RunBase 对话框装不下的参数界面。

## 1. 用代码打开窗体（书 7.5.7–7.5.8）

```xpp
Args m_args = new Args();
Object m_form;                                  // 用 Object 而非 FormRun
m_args.name(formstr(AXD_PackageTable_Join_fm));
m_args.record(InventTable);
m_form = classFactory.formRunClass(m_args);
m_form.init();
m_form.canModifyDS(false);                      // 调用窗体自定义方法
m_form.run();
m_form.detach();
```

关键点：
- **变量声明成 `Object`**：声明成 `FormRun` 时只能调系统方法，窗体自己的自定义方法调不到（编译器按静态类型检查）。
- `init()` → `run()` → `detach()` 三步缺一不可；`detach` 不调会残留窗体实例。
- 传参只能走 `Args`（`name`/`record`/`parm`/`design`）。

## 2. 运行时窗体（动态构造）

链条固定：`Form` → `FormBuildDesign` → `FormBuildDataSource`（`addDataSource(tablenum(...))`）→ `FormBuild*Control`（`addControl(FormControlType::..., "name")`）→ `classFactory.formRunClass(args)` → `init/run/detach`。

- 需要按表结构自动生成字段时用 `DictTable`（`fieldCnt()`/`fieldObject()`/`fieldNext()`）遍历；
- 标准实现参考：`SysTableBrowser`（按表号动态生成浏览器窗体）；
- 一般业务不要走这条路：动态窗体的可维护性、权限/BP 支持都远不如 AOT 窗体。

## 3. 运行时控件方法（书 7.5.9）

用途：不改原窗体，给它加上控件/覆盖控件事件。

```xpp
// 窗体 init
element.controlMethodOverload(true);                       // 开启方法重载
// 运行时加控件（Design.addControl）
// 动态方法命名：<控件名>_<被覆盖方法名>
public boolean cbReadOnly_modified()
{
    boolean ret = this.controlCallingMethod();             // 先调原方法
    ...
    return ret;
}
```

- **命名规则是硬约定**：`<控件名>_<方法名>`，名字不对就永远不被调用。
- `this.controlCallingMethod()` 取得控件原方法的调用句柄。
- **代码与 UI 分离**：`element.controlMethodOverloadObject(myRuntimeClass)` 把所有动态方法委托给一个类，窗体里不留大段逻辑。
- 加控件：`this.design().addControl(FormControlType::CheckBox, "cbReadOnly")`，再用 `moveControl()` 调到指定位置。

## 4. RunBase 对话框的运行时控件（书 7.5.10）

```xpp
protected Object dialog(DialogRunbase _dialog, boolean _forceOnClient)
{
    Dialog ret = super(_dialog, _forceOnClient);
    m_ctr = new DialogField(ret, typeid(ItemId), 9999);   // 9999 = 控件编号
    ret.addCtrlDialogField(m_ctr.name());
    m_ctr.init(ret);
    m_ctr.value(g_itemId);
    return ret;
}
```

- 对话框字段编号（示例 `9999`）决定动态方法名前缀：**`fld9999_1_lookup()`** = 编号 9999 的第 1 个控件上的 `lookup`。
- 挂动态方法需在 `dialogPostRun()` 里：
  ```xpp
  public void dialogPostRun(DialogRunbase _dialog)
  {
      super(_dialog);
      _dialog.dialogForm().formRun().controlMethodOverload(true);
      _dialog.dialogForm().formRun().controlMethodOverloadObject(this);
  }
  ```
- 参数序列化仍用 `#CurrentList` / `#CurrentVersion` 的 `pack/unpack`（RunBase 架构约定，见 `class/` 下批处理经验）。

## 5. 窗体对话框（复杂参数界面，书 7.5.11）

RunBase 对话框装不下（要 Grid、要图片、要多 Tab）时，用**窗体**做参数界面：

```xpp
// RunBase 侧
protected Object dialog(DialogRunbase _dialog, boolean _forceOnClient)
{
    return Dialog::newFormnameRunbase(formstr(BOMCalcDialog), this);
}
```

窗体侧要求：
1. `Design`：`Frame = Dialog`、`HideToolbar = Yes`（看起来像对话框而不是普通窗体）；
2. 放 `CommandButton`：Command = 确定 / 取消；
3. `init()` 里校验调用方：`element.args().caller()` 为空或不是 RunBase → `throw error(...)`，防止被当普通窗体打开；
4. 取回 RunBase 引用：`g_callFromDialog = element.args().caller().runbase();`，参数通过它的 `parmXxx()` 方法回传；
5. 参数最终仍由 RunBase 的 `pack/unpack` 持久化（`SysLastValue` 记录上次输入）。

书例：`BOMCalcJob` + `BOMCalcDialog`（BOM 计算参数）。同类标准实现：过账参数、报表参数窗体。

## 坑

1. `controlMethodOverload(true)` 只对**运行时注入**的控件方法生效；AOT 里已存在的方法重载仍按普通覆盖走。
2. 窗体对话框里直接改 RunBase 的成员变量会绕过 `parm` 校验，务必走 `parmXxx()`。
3. `Object` 类型调用编译期不检查方法名，**拼错方法名运行时才炸**——这是 `Object` 声明法的代价，写完先跑一遍。
4. 用代码开的窗体若忘记 `detach()`，连续打开会累积实例、内存持续上涨。

## 代码

`code/xpp-book-form-runtime.xpp`（打开窗体、运行时控件、RunBase 对话框字段、窗体对话框）
