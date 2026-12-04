# 窗体数据源（关联 / 访问控制 / 过滤 / 建记录）

- **适用**：AX 2009 窗体数据源；D365FO 概念对应（FormDataSource → Form data source）但 API 不同
- **来源**：《AX 2009 企业开发指南》第 7 章 7.4（书页 327–338）
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

窗体数据源做主子关联、要限制某些用户能改哪些字段、要按条件过滤记录、要用代码新增记录并让界面定位过去。

## 1. 数据源关联（书 7.4.1）

| 属性 | 作用 |
|---|---|
| `JoinSource` | 子数据源的父数据源（决定了关联链） |
| `LinkType` | `InnerJoin` / `OuterJoin` / `ExistJoin` / `NotExistJoin` / `Delayed` |
| `DelayActive` | 延迟激活：父行切换时才查子表，减少一次性加载量 |

要点：
- 关联字段由**表 Relations** 提供，数据源不重复定义；表上没定义关联时才在数据源上手工设 `JoinSource`。
- `ExistJoin`/`NotExistJoin` 用于"只判存在"，不取字段，性能更好。
- 显式写 `while select join` 时子表字段要按需取，别 `select *`（与 `table-indexes.md` 的字段裁剪原则一致）。

## 2. 数据源方法（书 7.4.2）

| 方法 | 用途 |
|---|---|
| `init()` | 数据源初始化：加 range、`cacheAddMethod`、设 `allowEdit` 等 |
| `active()` | 当前行变化后触发（联动另一数据源/刷新图片） |
| `executeQuery()` | 重查；**代码写在 `super()` 之前**才生效 |
| `initValue()` | 新建行的默认值（代码建行不自动调用，见 `table-methods.md`） |
| `linkActive()` | 主子联动激活时 |
| `write()` / `validateWrite()` | 保存前后校验 |
| `delete()` / `validateDelete()` | 删除前后校验 |
| `reread()` / `refresh()` / `research()` | 重读当前行 / 刷新缓存 / 整表重查 |

## 3. 窗体间关联（动态关联，书 7.4.3）

同一窗体被多处调用、每次要按不同字段关联时，用**动态关联**替换静态关联：

```xpp
// 数据源 init 中，super() 之后
this.query().dataSourceName("AXD_LinkedTableByExt").clearDynalinks();
this.query().dataSourceName("AXD_LinkedTableByExt").addDynalink(
    fieldnum(AXD_LinkedTableByExt, ItemGroupId),
    element.args().record(),
    fieldnum(InventTable, ItemGroupId));
```

- `clearDynalinks()` 后必须 `addDynalink()`，否则数据源失去关联变成全表。
- `element.args().record()` 是**调用方当前行**，跨窗体传筛选条件的标准做法。
- 发现系统默认关联字段的方法：建一个 Query，父表为第一个数据源、子表为第二个，把子数据源 `Relations` 属性设 Yes，自动生成的 Relations 节点即默认关联字段。

## 4. 访问控制（书 7.4.4）

三档，粒度从粗到细，**只能收紧不能放宽**（代码无法越过权限与表级限制）：

| 粒度 | 写法 | 影响范围 |
|---|---|---|
| 数据源 | `AXD_PackageLine_ds.allowCreate(false)` / `allowEdit(false)` / `allowDelete(false)` | 整个数据源 |
| 字段 | `AXD_PackageTable_ds.object(fieldnum(AXD_PackageTable, CurrencyCode)).allowEdit(false)` | 该字段的**所有**控件 |
| 控件 | `AXD_PackageTable_CurrencyCode.allowEdit(false)`（需 `AutoDeclaration=Yes`） | 仅这一个控件 |

坑：控件级只作用于该控件——Grid 里的 `CurrencyCode` 仍可编辑；同名字段出现 5 次就要写 5 次。**优先用字段级**，控件级只用于无绑定控件。

## 5. 过滤数据源（书 7.4.5）

```xpp
// classDeclaration
QueryBuildRange g_rangePosted;

// 数据源 init（super 之前挂 range）
g_rangePosted = AXD_SalesTable_ds.query()
    .dataSourceTable(tablenum(SalesTable))
    .addRange(fieldNum(SalesTable, SalesStatus));

// executeQuery（super 之前写条件）
if (AXD_AllOpen.checked())
    g_rangePosted.value(SysQuery::valueUnlimited());
else
    g_rangePosted.value("!" + queryValue(SalesStatus::Invoiced));
```

- `addRange` 返回 `QueryBuildRange`；`value()` 传 `"!值"` 表示**排除**。
- 代码加的 range 默认会出现在用户的查询对话框里，用户能删——要固定住：
  - `g_rangePosted.status(RangeStatus::Locked)`：可见但不可改
  - `g_rangePosted.status(RangeStatus::Hidden)`：完全隐藏（对话框内条件都是 AND，隐藏条件始终生效）
- 改完条件要**显式 `executeQuery()`**（勾选框/按钮场景），数据源 `executeQuery` 里的代码必须在 `super()` 前。
- 取数据源记录数：`SysQuery::CountTotal(DS.QueryRun())`。

## 6. 用数据源建记录（书 7.4.6）

界面新建行（Ctrl+N / 新建按钮）与代码建记录是两条路：

```xpp
FormDataSource m_CallerDataSource = _args.record().dataSource();
m_CallerDataSource.create(true);   // true = 立即插入数据库
```

经验：
1. **不要用 `table.insert()` + `findRecord()` 再定位**：`findRecord` 在 >1 万行时明显变慢，10 万行以上基本不可用。
2. `create()` 之后必须 `write()` → `reread()` → `refresh()` 三步，否则界面看不到新行。
3. **`DS.create()` 比表缓冲 `insert()` 慢一个量级**（要维护缓存、刷新界面）——批量建记录只用表缓冲，界面刷新放到最后。
4. 传递窗体对象/数据源引用用 `Args`（见 `form-methods.md`）。

## 代码

`code/xpp-book-form-datasource.xpp`（动态关联、访问控制、range、DS 建记录）
