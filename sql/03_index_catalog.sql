/*
ЛР № 4. Какие индексы уже существуют и что входит в их ключ?
Скрипт только читает системный каталог SQL Server.
*/

USE TechStore;
GO

SELECT
    N'TechStore.dbo.Orders' AS ObjectName,
    i.name AS IndexName,
    i.type_desc AS IndexType,
    ic.key_ordinal AS KeyPosition,
    ic.is_included_column AS IsIncluded,
    c.name AS ColumnName
FROM sys.indexes AS i
JOIN sys.index_columns AS ic
    ON ic.object_id = i.object_id
   AND ic.index_id = i.index_id
JOIN sys.columns AS c
    ON c.object_id = ic.object_id
   AND c.column_id = ic.column_id
WHERE i.object_id = OBJECT_ID(N'dbo.Orders', N'U')
ORDER BY
    i.index_id,
    ic.is_included_column,
    ic.key_ordinal,
    c.column_id;
GO

USE TechStore_DWH;
GO

SELECT
    N'TechStore_DWH.dbo.FactSales' AS ObjectName,
    i.name AS IndexName,
    i.type_desc AS IndexType,
    ic.key_ordinal AS KeyPosition,
    ic.is_included_column AS IsIncluded,
    c.name AS ColumnName
FROM sys.indexes AS i
JOIN sys.index_columns AS ic
    ON ic.object_id = i.object_id
   AND ic.index_id = i.index_id
JOIN sys.columns AS c
    ON c.object_id = ic.object_id
   AND c.column_id = ic.column_id
WHERE i.object_id = OBJECT_ID(N'dbo.FactSales', N'U')
ORDER BY
    i.index_id,
    ic.is_included_column,
    ic.key_ordinal,
    c.column_id;
GO
