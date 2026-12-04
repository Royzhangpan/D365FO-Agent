# 下拉框（Lookup）四种做法

- **适用**：AX 2009 字段/控件下拉框
- **来源**：《AX 2009 企业开发指南》第 7 章 7.6（书页 383–391）
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

给字段加候选值列表，并按业务条件过滤（只显示本组的物料、只要有库存的批次、只显示非临时表…）。

## 选型顺序（能不动代码就不动代码）

| 顺序 | 做法 | 何时用 | 成本 |
|---|---|---|---|
| 1 | **自动下拉框** | 常规外键：只显示主表记录 | 0 代码 |
| 2 | **动态下拉框**（`SysTableLookup`） | 要加过滤条件、要显示额外字段 | 一个方法 |
| 3 | **临时表下拉框** | 候选值算出来的（分组去重、多次运算） | 建临时表 + 方法 |
| 4 | **窗体下拉框** | 要分页、要显示图片、要多列复杂布局 | 建窗体 + EDT 配置 |

## 1. 自动下拉框（书 7.6.1，零代码）

1. 在**扩展类型（EDT）**上建 `Relations`：`Table` = 主表，`RelatedField` = 对应字段；
2. 把要显示的字段（含 `display` 方法）放进主表的 `AutoLookup` 字段组；
3. 保存编译 → 所有使用该 EDT 的字段自动获得下拉框。

要点：
- 下拉框默认显示主表**全部**记录；要筛选就在 Relations 节点下加"固定的相关字段"条件。
- 只放真正需要的列：`AutoLookup` 里的字段越多，下拉框越宽越慢。

## 2. 动态下拉框（书 7.6.2，`SysTableLookup`）

```xpp
// 定义在表上（可复用），客户端静态方法
static client void AXD_lookupByBuyer(FormStringControl _ctrl, ItemBuyerGroupId _buyer)
{
    SysTableLookup      lookup = SysTableLookup::newParameters(tablenum(InventTable), _ctrl);
    Query               query  = new Query();
    QueryBuildDataSource qbds  = query.addDataSource(tablenum(InventTable));

    lookup.addLookupField(fieldnum(InventTable, ItemId));
    lookup.addLookupField(fieldnum(InventTable, ItemBuyerGroupId));
    qbds.addRange(fieldNum(InventTable, ItemBuyerGroupId)).value(queryValue(_buyer));
    lookup.parmQuery(query);
    lookup.performFormLookup();
}

// 字段控件上覆盖 lookup
public void lookup(FormControl _formControl, str _filterStr)
{
    InventTable::AXD_lookupByBuyer(_formControl, purchTable.ItemBuyerGroupId);
}
```

API 细节：
- `newParameters(表号, 控件句柄 [, 第三个参数=true])`：第三参数控制是否高亮当前值。
- `addLookupField(字段号 [, 是否返回字段=false])`：若全部为 false，则返回**第一个**字段。
- `parmQuery(query)` 传过滤后的查询；`performFormLookup()` 才真正弹出。
- 方法声明 `static client`：纯 UI 轻量逻辑，不必跑在服务器端。

## 3. 临时表下拉框（书 7.6.3）

候选值靠 Query 拿不到时（要分组去重、要多次运算），先把结果塞进临时表：

1. 建临时表（`Temporary = Yes`），字段来自目标 EDT；
2. `lookup` 里循环 `insert` 到临时表；
3. `SysTableLookup::newParameters(tablenum(TmpTable), this)` + **`lookup.parmTmpBuffer(tmpTable)`**（这一行是关键，不传临时表实例就查不到数据）；
4. `query.addDataSource(tablenum(TmpTable))` + `parmQuery` + `performFormLookup`。

**只想去重**时不用临时表，直接让查询分组：

```xpp
qbs.orderMode(OrderMode::GroupBy);
qbs.addSortField(fieldnum(UtilElements, name));
// 另外：先 this.text("") 清空输入框，否则过滤后会显示重复值
```

## 4. 窗体下拉框（书 7.6.4）

需要分页/图片/多列时，用**窗体**当选择器（书例：物料下拉框右侧显示物料图片）：

1. 建窗体，数据源只读：`AllowEdit/AllowCreate/AllowDelete/AllowCheck/InsertAtEnd/InsertIfEmpty` 全设 No；
2. `Design`：`Frame = Border`、`WindowType = Popup`、`HideToolbar = No`；
3. `init()` 里 `element.selectMode(InventTable_ItemId);` —— **指定哪个控件作为返回值**（控件需 `AutoDeclaration=Yes`）；
4. `run()` 里用 `SysTableLookup::getCallerStringControl(element.args())` 取调用方控件，`SysTableLookup::filterLookupPreRun(...)` 在 `super()` 前、`filterLookupPostRun(...)` 在 `super()` 后——这两步让窗体下拉框具备"输入字符即过滤"的原生行为；
5. 数据源 `init()` 里 `this.query(new Query())` 重建查询（清掉自动生成的窗体间关联），或 `this.query().dataSourceNo(1).clearDynalinks();`；
6. 数据源 `active()` 里按当前行加载图片（详见 `form-images.md`）；
7. 最后把 EDT 的 **`FormHelp`** 属性设成该窗体名 → 所有用这个 EDT 的字段都用这个下拉窗体。

书例窗体：`AXD_LookupItemIdWithImg`。

## 坑（书里明确点出的三点）

1. **下拉框不是校验**：用户可以直接手输编码绕过过滤 → 必须同时覆盖该字段的 `validate()` 做最终校验。
2. **过滤依据别只在一个入口做**：书例按"采购员组"过滤物料，但采购单还能从询价单、计划采购单、企业门户创建 → 这些入口都要同样限制。
3. **前置条件可能变**：允许新建行后改表头的采购员组，会让已有行的物料与组不匹配 → 有明细时禁止改组。

## 代码

`code/xpp-book-form-lookup.xpp`（动态下拉框、临时表下拉框、Group By 去重、窗体下拉框的 init/run）
