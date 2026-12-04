# 新增/扩展库存维度

- **适用**：AX 2009 库存维度（InventDim）扩展；D365FO 已改为 Storage/Tracking dimension 框架，做法完全不同
- **来源**：《AX 2009 企业开发指南》第 7 章 7.8（书页 398–410）
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

客户要按"颜色""批次属性""货主"等新维度管库存：入库要录、库存要分维度统计、报表要按维度汇总。

## 结论先行

**库存维度扩展是 AX 2009 里改动面最大的一类需求**，横跨数据字典、宏、类、窗体、报表、数据升级。评估工作量时按"打穿十几个对象"来算，不要当普通加字段。

## 涉及改动清单（书 7.8.1）

| 层次 | 改动 |
|---|---|
| EDT | 新建维度 EDT（String），`Relations` 指向维度值表 |
| 维度值表 | 新建维护表（编码 + 名称），设 `AutoLookup`/`AutoReport`/`Overview` 字段组、编码唯一索引 |
| `InventDim` 表 | 加字段（类型 = 新 EDT）；补索引/字段组 |
| 库存表 | 若维度要参与库存数量切分：`InventSum`、`InventTrans`、`InventOnhand` 等需同步加字段 |
| 宏 | `#InventDim`、`#InventDimJoin`、`#InventDimSelect`、`#InventDimGroupAll` 一类宏里加维度——AX 2009 靠宏拼维度字段清单，**漏一处就出现"查询字段不匹配"或维度丢失** |
| `InventDim` 表（表方法） | `InventDim::findOrCreate`、`find`、`findOrCreateBlank` 等表静态方法（**`InventDim` 是表，不是类**；方法路径 `/Tables/InventDim/Methods/*`，无 `clearCache`） |
| 窗体 | 用 `InventDimCtrl_Frm` 管理的维度控件组（见下节） |
| 数据 | 存量数据升级脚本（新字段默认值）、维度组合表回填 |

## 维度在窗体上的显示（书 7.8.2；已按 D365FO 标准窗体实证校正）

库存维度控件不是一个个独立控件，而是由 `InventDimCtrl_Frm` 及其**按场景派生的子类**统一管理"显示哪些维度、哪些可编辑、哪些必填"。

已用环境中的标准窗体 `InventOnhandItem`（ApplicationSuite）核对实际形态（2026-12-04）：

| 环节 | 实际做法 |
|---|---|
| 成员变量 | 声明**具体子类**：`InventDimCtrl_Frm_OnhandItem inventDimFormSetup;` |
| 创建 | 子类静态构造 `InventDimCtrl_Frm_OnhandItem::newFromForm(FormRun _formRun)`；基类只有无参 `construct()` |
| 回调 | 框架**不直接读成员变量**，而是按基类 `InventDimCtrl_Frm::inventDimSetupObjectMethod()`（返回 `IdentifierName`）约定的名字，回调窗体上的 `inventDimSetupObject()` |
| 刷新 | 窗体把刷新收敛成 `updateDesign(InventDimFormDesignUpdate _mode)`，内部调 `formActiveSetup(InventDimGroupSetup)` / `formSetControls(lockForm, resizeGrid)` |
| 可见性 | 由 `parmDimParmVisibleGrid(...)` / `initDimParmVisibleGrid()` + 维度组 `InventDimGroupSetup` 决定，**不要写死在控件属性里** |
| 选子类 | 派生链 `InventDimCtrl_Frm` → `InventDimCtrl_Frm_OnHand` → `InventDimCtrl_Frm_OnhandItem`；选哪个子类就是选"本场景默认显示/必填哪些维度" |

要点：
- **新维度要在所用子类的维度清单里注册**，否则界面永远看不到——注册点是"子类"而不是基类。
- 书里写的 `newFromFormDim(...)` 在 D365FO 中**不存在**，按 `newFromForm(...)` 写。
- 同族子类非常多（`InventDimCtrl_Frm_Mov_*`、`_WHS*`、`_Lookup`、`_OnHand*` 等），做新窗体时优先找语义最近的现成子类继承，而不是从基类硬写。

## 维度查找/校验（书 7.8.3）

- 维度组合的下拉框由框架提供（`InventDim` 相关 lookup），新维度加好后自动出现在组合下拉里；
- 新维度值的 `validate` 要自己做业务校验（如货主必须是有效供应商）；
- 维度组合是"存在即复用"：`InventDim::findOrCreate(inventDim)` 找不到就新建一条 `InventDim` 记录——**维度组合表会快速膨胀**，维度越多组合数越爆炸，评估性能时留意。

## 坑（血泪清单）

1. **宏漏改**：维度字段散落在多个宏里，编译能过、运行时维度错位，排查极痛苦——改前把宏里所有维度出现点列清单逐条勾。
2. **缓存**：维度配置在进程内按字典/用户设置缓存，改完"代码对、界面/数据还是旧"十有八九是缓存——但别去找 `InventDim::clearCache()`，**D365FO 没有这个方法**（`InventDim` 是表，表方法清单里只有 `find`/`findOrCreate`/`clearField` 一类），实际按改动性质选：元数据变更（EDT/字段/表结构）用 `SysFlushDictionary`（清字典缓存），用户设置类用 `SysFlushData`，AOD 级用 `SysFlushAOD`；开发环境最省事是重新生成 + 重启 IIS/AOS 服务。
3. **报表/查询**：所有 `select` 里用宏展开维度字段的地方都要跟着改；漏掉的地方显示空维度而不是报错。
4. **存量数据**：新维度字段对历史记录是空值，与"默认维度"是两回事，需要显式升级脚本。
5. **维度组合的字符串键**：维度值用编码（Code）而非 `RecId` 关联，编码改名的历史数据要一并处理。

## 代码

`code/xpp-book-invent-dim.xpp`（维度字段查询宏用法、`InventDim::findOrCreate`、`InventDimCtrl_Frm` 挂接骨架）
