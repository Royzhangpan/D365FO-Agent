-- DYNAMICSXREFDB 标准配方（配套文档：references/development-workflow.md"标准代码定位"节）
-- 连接（Windows 凭证直连，已验证）：
sqlcmd -S localhost -E -d DYNAMICSXREFDB

-- ============================================
-- 配方① 反查调用方（INBOUND）："这个方法/类/表被谁用"
-- 替换 <类名>/<方法名>；元数据级对象换 plain 路径（如 'SecurityPrivilege/<名>'）
-- ============================================
SELECT src.Path, ref.Kind
FROM dbo.[References] ref
JOIN dbo.Names src ON ref.SourceId = src.Id
WHERE ref.TargetId = (SELECT Id FROM dbo.Names WHERE Path = '/Classes/<类名>/Methods/<方法名>');

-- 已验证实例：/Classes/HSOBONIntegrationServiceBase/Methods/processRequest 的 INBOUND
-- 精确返回 5 个接口实现方法（InventoryAdjustment/InventoryTransfer/PurchaseInvoice/SalesInvoice/SalesPayment）

-- ============================================
-- 配方② 正查依赖（OUTBOUND）："参考标准代码前先看它调了什么"（画调用链）
-- ============================================
SELECT tgt.Path, ref.Kind
FROM dbo.[References] ref
JOIN dbo.Names tgt ON ref.TargetId = tgt.Id
WHERE ref.SourceId = (SELECT Id FROM dbo.Names WHERE Path = '/Classes/<类名>/Methods/<方法名>');

-- ============================================
-- 配方③ 孤儿核对："哪些元素没有任何引用"（XREF 与 axdb 元数据表比对）
-- 用途：交付前找死权限/死菜单项；同模式可查孤儿类、孤儿 EDT
-- ============================================
if OBJECT_ID('tempdb..#Privilege') is not null
drop table #Privilege
select  nameSource.Path Source, REPLACE(nameTarget.Path, 'SecurityPrivilege/', '') Targe into #Privilege from DYNAMICSXREFDB.dbo.[References] ref
inner join  DYNAMICSXREFDB.dbo.Names nameSource
on ref.SourceId = nameSource.Id
inner join DYNAMICSXREFDB.dbo.Names nameTarget
on ref.TargetId = nameTarget.Id
inner join DYNAMICSXREFDB.dbo.Modules modules
on modules.Id = nameTarget.ModuleId
and modules.Module in ('CB','CBRPT')
WHERE nameTarget.Path LIKE 'SecurityPrivilege%'

select * from axdb.dbo.SECURITYPRIVILEGE
where not exists (select * from #Privilege where Targe = axdb.dbo.SECURITYPRIVILEGE.IDENTIFIER)
and axdb.dbo.SECURITYPRIVILEGE.IDENTIFIER like 'CB%'

-- ============================================
-- 工具：元素前缀词表（确认某类元素的 plain/slash 格式时用）
-- ============================================
SELECT TOP 60 LEFT(Path, CHARINDEX('/', Path + '/') - 1) AS Prefix, COUNT(*) AS Cnt
FROM Names GROUP BY LEFT(Path, CHARINDEX('/', Path + '/') - 1) ORDER BY Cnt DESC;
