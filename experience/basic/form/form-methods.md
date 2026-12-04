# 窗体方法与全局实例

- **适用**：AX 2009 窗体（Form）开发；D365FO 无 FormRun/元素式写法，迁移前先核对现状
- **来源**：《微软 ERP Dynamics AX 2009 企业开发指南》第 7 章（书页 325–327）
- **隔离**：仅作编码参考，不构成规范；与 `d365fo-dev-standards` 冲突时以规范为准

## 场景

新建或改造窗体时：不知道代码该写进窗体方法、数据源方法还是类；不清楚 `element`、`xxx_ds` 这些全局实例从哪来、何时可用。

## 全局实例（书表 7-1）

| 实例 | 类型 | 说明 |
|---|---|---|
| `element` | `FormRun` | 窗体运行实例，访问设计/控件/`args()` |
| `<数据源名>` | 表缓冲 | 当前行记录（如 `InventTable`） |
| `<数据源名>_ds` | `FormDataSource` | 数据源对象，调 `query()`/`cursor()`/`getFirst()` |
| `<数据源名>_q` | `Query` | 等价 `<DS>_ds.query()` |
| `<数据源名>_qR` | `QueryRun` | 等价 `<DS>_ds.queryRun()` |
| `<控件名>` | `Form*Control` | 仅当控件 `AutoDeclaration = Yes` 才可用 |

数据源名改名后这些实例名同步变；改名前写的代码全部要跟着改——**窗体数据源名称是隐式 API**。

## 常被覆盖的窗体方法（书表 7-2）

| 方法 | 触发时机 / 用途 |
|---|---|
| `init()` | 窗体创建阶段；`super()` 之后才能用 `element.args()`，入参读取放这里 |
| `run()` | 窗体首次显示前；`super()` 内部才真正打开界面 |
| `activate()` | 窗体获得焦点 |
| `canClose()` | 返回 `false` 阻止关闭（未保存/未校验拦截） |
| `close()` | 关闭前清理；清理代码放 `super()` 之前 |
| `closeOk()` | 单击"确定"按钮 |
| 取消按钮方法 | 单击"取消"按钮时触发；`super()` 中调 `canClose` 判断能否关闭；书例 `SalesCreateOrder`（AX 标准方法名 `closeCancel`） |
| `controlMethodOverload()` | 返回 `true` 启用运行时控件方法重载，见 `form-runtime.md` |
| `resize()` | 窗体尺寸变化，自适应调整控件 |
| `selectControl()` | 指定启动时的焦点控件 |

## 经验

1. **系统方法一律先 `super()`**（窗体、数据源、控件同理）：`init` 里先 super 才能读 `args`；`close` 里清理代码要在 super 前，因为 super 之后窗体与控件已释放。
2. 窗体方法与数据源方法**只做 UI 交互粘合**，业务逻辑抽到类里——书在多处强调"数据源方法保持轻量"，重逻辑进类后可在批处理/其他入口复用。
3. `element.args()` 是窗体间传参的唯一通道：`args.record()`（调用方当前记录）、`args.dataset()`（整表）、`args.parm()`（字符串参数）、`args.caller()`（调用方对象）、`args.menuItemName()`。
4. 数据源改名/加字段是"隐式接口变更"：所有引用 `<DS>_ds`、字段组的代码与窗体都会受影响，改前先全文检索。
5. 不确定触发顺序时，用 `info()` 在候选方法里打点跑一遍，比猜可靠——窗体、数据源、控件三层事件顺序在不同操作下并不一致。

## 代码

- `code/xpp-book-form-datasource.xpp`：数据源方法样板
- `code/xpp-book-form-runtime.xpp`：用代码开关窗体、运行时控件方法重载
