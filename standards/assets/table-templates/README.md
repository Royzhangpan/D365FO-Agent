# 表模板选择指南

创建新表前，先按使用场景选择模板，复制后替换占位符 `<HSO<XxxTable>>` 等再落盘。TableGroup 与 CacheLookup 是核心决策，对照如下（参考标准表）：

| 场景 | 模板文件 | 参考表 | TableGroup | CacheLookup |
|---|---|---|---|---|
| 参数表（每法人一条记录） | `TblParameter.axtable.xml` | VendParameters | Parameter | EntireTable |
| 单据头 | `TblJournalHeader.axtable.xml` | InventJournalTable | WorksheetHeader | Found |
| 单据行 | `TblJournalLine.axtable.xml` | InventJournalTrans | Transaction | NotInTTS |
| 主数据 | `TblMain.axtable.xml` | CustTable | Main | Found |
| 交易记录 | `TblTransaction.axtable.xml` | InventTrans | Transaction | NotInTTS |
| 多记录设置/分组 | `TblGroup.axtable.xml` | SalesPool | Group | Found |

## 使用规则

1. **复制模板 → 替换占位符**：`<HSO<XxxTable>>`、`<HSO<XxxTable>Idx>`、字段名、标签。
2. 每个模板已内置规范要素：唯一主索引、字段组（含 Overview）、find/exist/validateWrite 方法、`<remarks>` 中的 DeveloperDocumentation 占位。
3. 新表默认不建 Data Entity，除非功能文档明确要求。
4. 命名遵循 `naming-and-elements.md`：表名单数名词 + 前缀；索引命名 `<TableName>Idx`；关系名 = 相关表名。
5. 逐一核对默认属性；CacheLookup 一旦与模板不同，必须在交付说明中给出理由。
6. EntireTable 缓存表在 insert/update/delete 时缓存全部失效，仅限每法人一记录或极少记录的参数表。
7. 高数据量 Transaction 表：select 必须带字段列表；索引按常用查询模式设计并控制数量。

## 占位符约定

- `HSO<XxxTable>`：表名（单数名词，PascalCase）
- `<HSO<XxxTable>Idx>`：唯一主索引名
- `HSO_FDD###_LabelName`：标签引用（先建标签再引用）
- `<XxxHelp>`：DeveloperDocumentation 文本
