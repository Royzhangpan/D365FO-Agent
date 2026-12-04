# 表关联与删除触发事件经验

> **来源**：《微软 ERP Dynamics AX 2009 企业开发指南》第 3 章书摘（书页 75–80；2026-12-04 按表侧面拆分）。
> **隔离声明**：经验参考非规范；与 `d365fo-dev-standards` 冲突以规范为准。

## 关联与删除触发事件（书页 75–80）
- **场景**：主从表、通用外键、级联删除。
- **经验**：
  1. 主从关联在**外键表（子表）**的 Relations 节点建：字段+RelatedField 指向主表；表关系会覆盖 EDT 上定义的关系规则。
  2. 关系类型除"标准"外还有"固定字段""固定的相关字段"（给关系附加常量条件，如 InventTrans.TransType == 3）；多态关联（Polymorphic Associations，如 PriceDiscTable）让同一字段按枚举值映射到不同主表。
  3. 通用关联（Generic Record Reference）：`RefRecId` 关联指定表任意记录；`RefRecId + RefTableID` 关联指定若干表（Address 表）；`RefRecId + Common` 关联任意表的任意记录。
  4. **DeleteActions**：定义在主表，子表要删的记录写在 DeleteActions 节点；**前提是子表建立了到主表的 Relations**，没有关系则 Cascade 对子表无影响。
  5. 四种删除类型：`None`（不触发）/ `Cascade`（删子表相关记录）/ `Restricted`（有子表记录则报错禁止删）/ `Cascade+Restricted`（窗体/表浏览器删除按 Restricted 阻止，X++ 代码删除按 Cascade 全删；多层主从会连带下级）——书中注明"过于晦涩，实际很少用"。
- **与规范的关系**：不冲突；规范"显式 Relations + OnDelete"与 Cascade/Restricted 语义对应。
