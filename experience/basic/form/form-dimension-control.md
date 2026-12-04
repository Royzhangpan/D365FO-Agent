# 财务维度控件（SegmentedEntry / DimensionEntryControl）

- **适用**：窗体上要让用户选会计科目或财务维度值（参数设置里的科目 / 日记账的科目+其他维度 / 单据的纯财务维度）
- **来源**：用户口述三种形态与参考窗体 + 环境实证（XREF / ApplicationSuite 窗体元数据 / 类方法清单），2026-12-04；③ 的控件名经用户更正为 `DimensionEntryControlLine`
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

窗体上选会计科目或财务维度值。三种形态分属**两类控件**——①② 是框架内置的 `SegmentedEntry`（差别在绑定字段、controller、是否配 AccountType 下拉）；③ 是**自定义控件（Custom）**，`FormControl class` 绑 `DimensionEntryControl`。别在元数据里搜 `<Type>DimensionEntry</Type>` 找它（自定义控件不按该类型名存储，搜不到），也不要据此当成"已废弃的 AX2012 控件"。

## 1. 三种形态对照

| 形态 | 控件 | 绑定字段 / 存储 | Controller |
|---|---|---|---|
| ① 参数/设置表里选**会计科目** | `SegmentedEntry` | `LedgerDimension`（Int64，EDT `LedgerDimensionAccount`） | `LedgerDimensionEntryController` |
| ② **科目 + 其他维度**，可切账户类型 | `SegmentedEntry` + 兄弟 `ComboBox` | `LedgerDimension`（Int64） + `AccountType`（枚举 `LedgerJournalACType`） | `LedgerDimensionEntryController` + `parmAccountTypeEnumValue(...)` |
| ③ **只有财务维度**，不含科目 | **自定义控件（Custom）**，`FormControl class` = `DimensionEntryControl` | `DefaultDimension`（Int64，EDT `DimensionDefault`） | 控件内部用 `DimensionEntryController`（`newForExtendedDataTypeName('DimensionDefault')`）管维度集合与校验 |

参考窗体（用户指定 + 环境核对）：

| 形态 | 参考 | 说明 |
|---|---|---|
| ① | `HSOBONInterfaceMappingTable` 的 `HSOBONInterfaceMappingTable_LedgerDimension` | HSO 本地化模型，元数据是 stub（未展开），只能确认表字段 `LedgerDimension` 为 Int64；同形态的完整可读实例是 `CustParameters.CreditCardPosting_CreditCardPostingAccount`（`SegmentedEntry`，带 `lookup` / `checkUseCustomLookup`） |
| ② | `LedgerJournalTransDaily` 的 `LedgerJournalTrans_AccountNum` + `LedgerJournalTrans_AccountType` | 已实证：前者 `SegmentedEntry`，后者 `ComboBox`，两者成对出现 |
| ③ | `SalesTable` 的 `DimensionEntryControlLine` | XREF 实证完整路径：`Form/SalesTable/FormDesign/FormDesign/FormContainerControl/DimensionEntryControlLine/FormControlExtension/DimensionEntryControl`——控件挂在 `FormContainerControl`（TabPage）下，是自定义控件，绑定的类就是 `DimensionEntryControl`。**控件名全系统统一叫 `DimensionEntryControlLine`**：`PurchTable` / `VendEditInvoice` / `CustFreeInvoice` / `SalesQuotationTable` / `ProjAdjustment` / `InventTransferOrder` / `CPTransTR` 等数十个窗体同名复用，各窗体 FormAdaptor 也都有同名方法 `DimensionEntryControlLine()`。表字段 `SalesTable.DefaultDimension` = Int64 已确认 |

## 2. 配套表字段（**存储一律是 Int64 的维度组合 RecId，不是文本**）

| 表 | 字段 | 存储 | 备注 |
|---|---|---|---|
| `HSOBONInterfaceMappingTable` | `LedgerDimension` | Int64 | 会计科目组合 RecId |
| `LedgerJournalTrans` | `LedgerDimension` | Int64 | 科目组合 RecId |
| `LedgerJournalTrans` | `DefaultDimension` | Int64 | 默认维度组合 RecId |
| `LedgerJournalTrans` | `AccountType` | 枚举 `LedgerJournalACType` | `Ledger` / `Bank` / `Cust` / `Vend` / `Project` / `FixedAssets` … |
| `SalesTable` | `DefaultDimension` | Int64 | 默认维度组合 RecId |

**关键坑：`LedgerJournalTrans` 没有 `AccountNum` 物理字段。** 控件叫 `LedgerJournalTrans_AccountNum`，但控件名只是"数据源名_字段名"的历史命名，实际绑定的是 `LedgerDimension`（Int64）。按 `AccountNum` 去写 `select` / `where` 会编译不过。控件命名规律：`<数据源名>_<字段名>`，如 `BankCodaTransDefTable_LedgerDimension`、`Account_LedgerDimension`、`CreditCardPosting_CreditCardPostingAccount`。

## 3. 控件方法（`SegmentedEntry` 上真正挂的三个）

| 方法 | 签名 | 用途 |
|---|---|---|
| `lookup` | `public void lookup()` | 自定义查找（科目/维度值的选择列表） |
| `onSegmentChanged` | `public void onSegmentChanged(DimensionControlSegment _segment)` | 某一段（某个维度）值改变后联动——改完科目重算维度值、清空下级段等 |
| `checkUseCustomLookup` | `public boolean checkUseCustomLookup(int _accountTypeEnumValue, int _secondaryAccountTypeEnumValue)` | 按账户类型决定走不走自定义 lookup（②形态的标配） |

## 4. `AccountType` 联动的机制（②形态）

账户类型切换时，控件要按新类型重新决定"有哪些段、哪些可编辑、要不要锁主科目"，这套状态由 `SegmentedEntryControl` 负责：

- `parmAccountTypeEnumName` / `parmAccountTypeEnumValue` / `parmSecondaryAccountTypeEnumName` / `parmSecondaryAccountTypeEnumValue`：把账户类型枚举挂到控件上；
- `getStateOnAccountTypeChanged()`：切换时取新状态；
- `parmIncludeFinancialAccounts(...)`、`parmIsSingleSegment(...)`、`parmLockMainAccountSegment(...)`、`parmValidateBlockedForManualEntry(...)`：控制"是否含财务科目段 / 是否只显示一段 / 锁主科目 / 校验停用科目"。

ComboBox 的 `modified` 里切换账户类型后触发这套刷新（`LedgerJournalTransDaily` 的 `LedgerJournalTrans_AccountType` 就挂了 `modified`）。

## 5. Controller 类族怎么选

| 类 | 关键方法 | 用在哪 |
|---|---|---|
| `SegmentedEntryControl` | `parmControllerClassName`、`initializeController`、`parmAccountTypeEnumValue`、`getStateOnAccountTypeChanged` | 控件运行时本体；**形态由 `parmControllerClassName` 决定** |
| `LedgerDimensionEntryController` | `construct`、`initialize`、`mergeDefaultDimensions`、`parmCompany`、`validateValue`、`onCompanyChange` | 含科目（①②），需要公司上下文与默认维度合并 |
| `DimensionEntryController` | `newForClassName`、`newForExtendedDataTypeName`、`parmDimensionsToAllowEdit`、`parmDimensionsToDisplay`、`parmDimensionsToNotDisplay`、`parmDataSource`、`parmValueSetReferenceFieldName` | 纯维度（③） |
| `DimensionEntryControl` | `createControls`、`createMainGroupControl`、`createOptionsMenuControls`、`finderParentTabPageControl`、`parmDimensionValueSetId`、`parmDisplayedDimensionSet`、`parmEditableDimensionSet`、`setDatasourceFields`、`setDimensionValue`、`getAttributeValueSet`、`run`、`parmControllerClassName` | **自定义控件类**（窗体上 `DimensionEntryControlLine` 绑的就是它）：运行时自建内部子控件、挂维度选项菜单；内部再按 `parmControllerClassName` 取 controller |
| `LedgerDefaultDimensionEntryController` / `BudgetDefaultDimensionEntryController` / `PurchReqDefaultDimensionEntryController` / `InventSiteLinkedDimensionEntryController` | — | 特定业务场景的纯维度控制器，优先直接用现成的 |

## 6. ③形态：自定义控件 `DimensionEntryControlLine`

窗体上它就是一个**自定义控件（Custom）**，`FormControl class` 属性指定 `DimensionEntryControl`。内部的分段输入子控件由这个类在运行时 build（`createControls` / `createMainGroupControl` / `createOptionsMenuControls` / `finderParentTabPageControl`），所以设计器里看不到它内部有哪些段——这点和 ①② 的 `SegmentedEntry`（设计器里直接配段）完全不同。

- **属性**：`Data Source`（绑 `DefaultDimension` 所在数据源）、`Controller Class`（可选，维度 controller，默认走 `DimensionEntryController`）；
- **代码里取控件**：走 FormAdaptor，别硬编码控件名——`SalesTableFormAdaptor::DimensionEntryControlLine()`；`PurchTableFormAdaptor` / `VendEditInvoiceFormAdaptor`（另有 `DimensionEntryControlLinePurch`）/ `CustFreeInvoiceFormAdaptor` / `SalesQuotationTableFormAdaptor` / `ProjAdjustmentFormAdaptor` / `InventTransferOrderFormAdaptor` 等都有同名方法；
- **取值/赋值**：`setDimensionValue(...)` / `getAttributeValueSet(...)` / `setDatasourceFields(...)`；
- **dialog 里动态建**：用同一个类的 `createControls(...)`。

## 7. 参数窗体（①形态）的标准初始化入口

参数表窗体（`CustParameters` 之类）里有一个约定方法 `initSegmentedEntryControls()`（`CustParameters` 已实证存在），维度/科目控件在这里统一设定 controller 与段配置——**新增一个科目控件就加在这里**，不要在 `init` 里散着写。

- **代码**：`code/financial-dimension-control.xpp`
- **注意**：本地 AxForm XML 是**简化导出**——`SalesTable.xml` 107 个控件里查不到 `DimensionEntryControlLine`，判断控件是否存在要以 XREF 的 `Form/.../FormContainerControl/<控件名>/FormControlExtension/<控件类>` 路径为准，别拿 XML 搜索结果断定控件不存在。
