# 扩展机制：CoC、事件处理器、属性

## 优先级决策树
1. 先试 **CoC**（链式命令包装方法）——几乎所有场景的首选。
2. CoC 无法实现时（如响应标准委托、表事件 OnInserting 等事件订阅点），才用事件处理器。
3. 禁止使用 `PreHandlerFor`/`PostHandlerFor`（AX2012 式 pre/post），现在没有任何 CoC 替代不了的场景。
4. 使用事件处理器前必须确认没有等价 CoC 方案；不确定时与团队讨论。

## CoC（Chain of Command）
- 包装方法签名与基方法**完全一致**；有默认参数时包装方法签名**不含默认值**。
- 必须 `final` 类 + `[ExtensionOf]`；用 `next` 继续链。
- 只能包装 regular 类中的方法，扩展类中定义的方法不支持 CoC。
- 可包装未实现的系统方法（如窗体无 `run()` 实现时仍可 CoC 包装）。
- 窗体根级方法直接 `[ExtensionOf(formStr(Form))]`；数据源/数据字段/控件必须各自建扩展类：
  - `[ExtensionOf(formdatasourcestr(Form, DataSource1))]`
  - `[ExtensionOf(formdatafieldstr(Form, DataSource1, Field1))]`
  - `[ExtensionOf(formControlStr(Form, Button1))]`
- 窗体扩展类中用 `element.<变量>` 访问窗体成员。

## 影响包装行为的属性
- `[Hookable(false)]`：禁止 pre/post 事件订阅，同时该方法不能被 CoC 包装；private/protected 方法默认不可 hook，public 默认可。
- `[Wrappable(false)]`：禁止对 public/protected 方法 CoC；private 方法永远不可包装（`[Wrappable(true)]` 对 private 无效）；`final` 方法除非显式 `[Wrappable(true)]` 不可包装。
- `[Replaceable]`：允许跳过 `next` 调用（编译器不再强制）。默认不可替换；需显式标注；必须极少使用且**始终条件化**（如仅当某参数开关启用时替换）。典型场景：lookup 方法整体替换。

## 事件处理器（仅在必要时）
- 表/窗体的事件订阅点：右键事件 → Copy event handler method。
- 一个事件处理器可服务多个事件。
- 方法为静态，参数必须含 `XppPrePostArgs`（仅 PreHandlerFor/PostHandlerFor 需要，而这两者已被禁止，故实际主要是标准委托订阅：`[SubscribesTo(...)]`）。

## 扩展访问规则
- 扩展类可访问被扩展对象的 public/protected 成员。
- 扩展类上定义的 public 方法，在同 Model 内可直接当作被扩展对象的方法调用。
- 继承链：继承某类的子类也会继承其扩展类中的方法。
