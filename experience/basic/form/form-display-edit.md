# Display / Edit 方法（计算字段）

- **适用**：AX 2009 表或窗体数据源上的 display/edit 方法
- **来源**：《AX 2009 企业开发指南》第 7 章 7.5.6（书页 364–365）
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

界面上要显示一个"不是数据库字段"的值：本单累计金额、跨表汇总、按条件拼出来的描述。

## 两种方法

| 类型 | 关键字 | 读写 | 典型用途 |
|---|---|---|---|
| Display | `display` | 只读 | 汇总金额、跨表取名、状态派生值 |
| Edit | `edit` | 可读可写 | 在 Grid 里编辑一个虚拟值（勾选列、批量输入） |

```xpp
// Edit：_set = true 表示用户在写；返回当前值
edit CustName AXD_editCustomerName(boolean _set, CustName _name)
{
    if (_set && _name)
        this.CustName = _name;      // 或 update_recordSet 回写
    return this.CustName;
}

// Display：只读，直接返回值
display AmountCur AXD_getAllLineAmount()
{
    return (select sum(LineAmount) from SalesLine
                where SalesLine.SalesId == this.SalesId).LineAmount;
}
```

## 落地方式

1. 方法定义在**表**（推荐，可复用）或窗体数据源上。
2. 把方法从 AOT 拖到表的**字段组**（如 `Overview`）——所有以该字段组为 `DataGroup` 的 Grid 会自动出现这一列，不用逐窗体加控件。
3. 显示名称（Label）由返回值的 **EDT** 决定；要自定义 Label 就建一个 EDT 并把方法返回值类型改成它。

## 经验与坑

1. **不能过滤、不能排序**：display/edit 字段是计算出来的，Grid 上的筛选/排序对它无效——需要筛选的功能要落到真实字段或查询条件上。
2. **性能敏感**：每次窗体刷新会**逐行**重新计算，一个 Grid 显示 200 行就是 200 次计算。规则：
   - 逻辑重（跨表汇总、多次查询）→ 必须缓存：在数据源 `init()` 里 `this.cacheAddMethod(tablemethodstr(SalesLine, AXD_getAllLineAmount));`
   - 缓存只对**定义在表上的方法**有效；定义在数据源上的不参与缓存。
   - AX 2009 起 edit 方法也支持缓存（更早版本只有 display 支持）。
3. 大量 display 字段 + 大数据量 = 界面卡顿的第一嫌疑人；改造成本最低的优化是减少 display 字段、把汇总落到表字段在保存时算好。
4. **BP 检查**会对 display/edit 方法报"记录级安全"警告（编译器诊断级别 4），确认无风险后在方法首行加 `//BP deviation documented` 抑制。
5. Edit 方法做写入时注意事务：窗体里 `_set` 触发是逐字段的，批量场景不要在 edit 里开 `ttsbegin/ttscommit`。

## 代码

`code/xpp-book-form-grid.xpp`（含 edit 方法做虚拟勾选列的完整骨架）
