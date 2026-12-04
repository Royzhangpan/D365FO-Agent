# 财务业务经验

## 财务维度控件（SegmentedEntry）三种形态与配套字段

- **场景**：窗体上要让用户选会计科目或财务维度值。
- **前提/边界**：D365FO 里三种形态**共用同一个控件类型 `SegmentedEntry`**，差别不在控件类型，而在「绑定哪个字段（EDT）」+「指定哪个 controller」+「有没有配账户类型下拉」。AX 2012 时代的 `DimensionEntryControl` 控件类型在 D365FO 元数据里已不存在（`<Type>DimensionEntry</Type>` 全库无匹配）。
- **经验**：

### 1. 三种形态对照

| 形态 | 控件 | 绑定字段 / 存储 | Controller |
|---|---|---|---|
| ① 参数/设置表里选**会计科目** | `SegmentedEntry` | `LedgerDimension`（Int64，EDT `LedgerDimensionAccount`） | `LedgerDimensionEntryController` |
| ② **科目 + 其他维度**，可切账户类型 | `SegmentedEntry` + 兄弟 `ComboBox` | `LedgerDimension`（Int64） + `AccountType`（枚举 `LedgerJournalACType`） | `LedgerDimensionEntryController` + `parmAccountTypeEnumValue(...)` |
| ③ **只有财务维度**，不含科目 | `SegmentedEntry` | `DefaultDimension`（Int64，EDT `DimensionDefault`） | `DimensionEntryController`（`newForExtendedDataTypeName('DimensionDefault')`）；dialog 里动态建用 `DimensionEntryControl::createControls(...)` |

参考窗体（用户指定 + 环境核对）：

| 形态 | 参考 | 说明 |
|---|---|---|
| ① | `HSOBONInterfaceMappingTable` 的 `HSOBONInterfaceMappingTable_LedgerDimension` | HSO 本地化模型，元数据是 stub（未展开），只能确认表字段 `LedgerDimension` 为 Int64；同形态的完整可读实例是 `CustParameters.CreditCardPosting_CreditCardPostingAccount`（`SegmentedEntry`，带 `lookup` / `checkUseCustomLookup`） |
| ② | `LedgerJournalTransDaily` 的 `LedgerJournalTrans_AccountNum` + `LedgerJournalTrans_AccountType` | 已实证：前者 `SegmentedEntry`，后者 `ComboBox`，两者成对出现 |
| ③ | `SalesTable` 的财务维度 Tab（`TabFinancialDimensionLine`） | 注意：`SalesTable` 窗体本体元数据里**没有**这个控件名（107 个控件全查过），XREF 里命中它的是 `SalesTableVoided` 窗体和 `SalesTableFormAdaptor` 的方法名 `TabFinancialDimensionLine`——说明该 FastTab 在**窗体扩展**里，扩展元数据未导出。表字段 `SalesTable.DefaultDimension` = Int64 已确认 |

### 2. 配套表字段（**存储一律是 Int64 的维度组合 RecId，不是文本**）

| 表 | 字段 | 存储 | 备注 |
|---|---|---|---|
| `HSOBONInterfaceMappingTable` | `LedgerDimension` | Int64 | 会计科目组合 RecId |
| `LedgerJournalTrans` | `LedgerDimension` | Int64 | 科目组合 RecId |
| `LedgerJournalTrans` | `DefaultDimension` | Int64 | 默认维度组合 RecId |
| `LedgerJournalTrans` | `AccountType` | 枚举 `LedgerJournalACType` | `Ledger` / `Bank` / `Cust` / `Vend` / `Project` / `FixedAssets` … |
| `SalesTable` | `DefaultDimension` | Int64 | 默认维度组合 RecId |

**关键坑：`LedgerJournalTrans` 没有 `AccountNum` 物理字段。** 控件叫 `LedgerJournalTrans_AccountNum`，但控件名只是"数据源名_字段名"的历史命名，实际绑定的是 `LedgerDimension`（Int64）。按 `AccountNum` 去写 `select` / `where` 会编译不过。控件命名规律：`<数据源名>_<字段名>`，如 `BankCodaTransDefTable_LedgerDimension`、`Account_LedgerDimension`、`CreditCardPosting_CreditCardPostingAccount`。

### 3. 控件方法（`SegmentedEntry` 上真正挂的三个）

| 方法 | 签名 | 用途 |
|---|---|---|
| `lookup` | `public void lookup()` | 自定义查找（科目/维度值的选择列表） |
| `onSegmentChanged` | `public void onSegmentChanged(DimensionControlSegment _segment)` | 某一段（某个维度）值改变后联动——改完科目重算维度值、清空下级段等 |
| `checkUseCustomLookup` | `public boolean checkUseCustomLookup(int _accountTypeEnumValue, int _secondaryAccountTypeEnumValue)` | 按账户类型决定走不走自定义 lookup（②形态的标配） |

### 4. `AccountType` 联动的机制（②形态）

账户类型切换时，控件要按新类型重新决定"有哪些段、哪些可编辑、要不要锁主科目"，这套状态由 `SegmentedEntryControl` 负责：

- `parmAccountTypeEnumName` / `parmAccountTypeEnumValue` / `parmSecondaryAccountTypeEnumName` / `parmSecondaryAccountTypeEnumValue`：把账户类型枚举挂到控件上；
- `getStateOnAccountTypeChanged()`：切换时取新状态；
- `parmIncludeFinancialAccounts(...)`、`parmIsSingleSegment(...)`、`parmLockMainAccountSegment(...)`、`parmValidateBlockedForManualEntry(...)`：控制"是否含财务科目段 / 是否只显示一段 / 锁主科目 / 校验停用科目"。

ComboBox 的 `modified` 里切换账户类型后触发这套刷新（`LedgerJournalTransDaily` 的 `LedgerJournalTrans_AccountType` 就挂了 `modified`）。

### 5. Controller 类族怎么选

| 类 | 关键方法 | 用在哪 |
|---|---|---|
| `SegmentedEntryControl` | `parmControllerClassName`、`initializeController`、`parmAccountTypeEnumValue`、`getStateOnAccountTypeChanged` | 控件运行时本体；**形态由 `parmControllerClassName` 决定** |
| `LedgerDimensionEntryController` | `construct`、`initialize`、`mergeDefaultDimensions`、`parmCompany`、`validateValue`、`onCompanyChange` | 含科目（①②），需要公司上下文与默认维度合并 |
| `DimensionEntryController` | `newForClassName`、`newForExtendedDataTypeName`、`parmDimensionsToAllowEdit`、`parmDimensionsToDisplay`、`parmDimensionsToNotDisplay`、`parmDataSource`、`parmValueSetReferenceFieldName` | 纯维度（③） |
| `DimensionEntryControl` | `createControls`、`parmDimensionValueSetId`、`parmDisplayedDimensionSet`、`parmEditableDimensionSet`、`setDimensionValue`、`getAttributeValueSet`、`setDatasourceFields`、`run` | 在 dialog/代码里**动态生成**维度控件（不是窗体控件类型） |
| `LedgerDefaultDimensionEntryController` / `BudgetDefaultDimensionEntryController` / `PurchReqDefaultDimensionEntryController` / `InventSiteLinkedDimensionEntryController` | — | 特定业务场景的纯维度控制器，优先直接用现成的 |

### 6. 参数窗体（①形态）的标准初始化入口

参数表窗体（`CustParameters` 之类）里有一个约定方法 `initSegmentedEntryControls()`（`CustParameters` 已实证存在），维度/科目控件在这里统一设定 controller 与段配置——**新增一个科目控件就加在这里**，不要在 `init` 里散着写。

- **代码**：`code/financial-dimension-control.xpp`
- **来源**：用户口述（三种形态与参考窗体）+ 环境实证（XREF / ApplicationSuite 窗体元数据 / 类方法清单），2026-12-04
- **与规范的关系**：不冲突。注意这条经验里"③ 用 SegmentedEntry 绑定 DimensionDefault"是从 controller 类族 API 推断的，未取到窗体实例，落地时以设计器里拖字段的实际生成为准。
