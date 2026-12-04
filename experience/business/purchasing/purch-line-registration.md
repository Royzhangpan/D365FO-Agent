# 采购业务经验

## 采购订单行收货登记（WMS 登记，InventTransWMS_Register 模式）
- **场景**：外部/接口数据先落地到 staging 表（示例 `RMSPurchaseOrderReceiveStaging_AAA`），代码按 staging 行对采购订单行做**收货登记**——把收货数量与库位登记到库存事务上（物理登记，**不是过账装箱单**；装箱单过账通常在此之后的流程）。
- **前提/边界**：
  - 采购行必须已有 `InventTransId`（即行已创建、库存事务已开立）
  - 收货库位（站点/仓库/WMS 库位）来自 staging 外部数据，覆盖行默认维度
  - 这是实例方法，属于处理 staging 数据的类（外层应有遍历 staging 的调用方）
- **经验**（标准五步序列，可直接套用到任何"登记库存事务"场景）：
  1. **行定位**：`PurchLine::findInventTransId(_staging.LotId)`——staging 的 LotId 存的是采购行 `InventTransId`（行批次号）；再 `InventTrans::findTransId(pLine.InventTransId)` 取库存事务。
  2. **维度构造**：`pLine.inventDim()` 取行默认维度 → 用 staging 值覆盖 `InventSiteId` / `InventLocationId` / `wMSLocationId`。
  3. **登记器初始化**：`InventTransWMS_Register::newStandard(tmpITWMS)` 创建登记器 → `initFromInventTransInventTransOrigin(tmpITWMS, inventTrans, InventTransOrigin::find(inventTrans.InventTransOrigin))` 把事务来源信息灌进 `TmpInventTransWMS`。
  4. **登记行赋值**：`tmpITWMS.InventQty = 数量`；`tmpITWMS.InventDimId = InventDim::findOrCreate(inventDim).inventDimId`——`findOrCreate` 自动创建不存在的维度组合并返回 DimId。
  5. **提交**：`writeTmpInventTransWMS(tmpITWMS, inventTrans, inventDim)` 写登记缓冲 → `updateInvent(pLine)` 执行实际登记。
- **附带惯例**：`purchIdRg` 累积本次处理的采购单号（逗号分隔），供后续流程（如装箱单过账）按单号集合处理。
- **代码**：`code/purch-line-registration.xpp`
- **来源**：用户口述，2026-12-04
- **与规范的关系**：不冲突；`InventTransWMS_Register` / `TmpInventTransWMS` 在 D365FO 中仍然存在，模式可延续；staging 表命名与对象前缀遵循规范。
