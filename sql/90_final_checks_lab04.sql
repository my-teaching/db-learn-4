/*
ЛР № 4. Итоговая контрольная точка для передачи TechStore в ЛР № 5.
Не изменяет данные и индексы.

Проверяются имена и состав индексов, данные и новое VIEW dbo.vw_CustomerOrders.
Ни один исходный объект TechStore не изменяется.
*/

IF OBJECT_ID(N'TechStore.dbo.vw_CustomerOrders', N'V') IS NULL
    THROW 51427, N'Нет представления TechStore.dbo.vw_CustomerOrders.', 1;
GO

IF NOT EXISTS (
    SELECT 1
    FROM TechStore.sys.indexes AS i
    JOIN TechStore.sys.objects AS o
        ON o.object_id = i.object_id
    JOIN TechStore.sys.schemas AS s
        ON s.schema_id = o.schema_id
    WHERE s.name = N'dbo'
      AND o.name = N'Orders'
      AND i.name = N'IX_TS_Orders_CustomerDate'
)
    THROW 51421, N'Не найден индекс IX_TS_Orders_CustomerDate в TechStore.dbo.Orders.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM TechStore_DWH.sys.indexes AS i
    JOIN TechStore_DWH.sys.objects AS o
        ON o.object_id = i.object_id
    JOIN TechStore_DWH.sys.schemas AS s
        ON s.schema_id = o.schema_id
    WHERE s.name = N'dbo'
      AND o.name = N'FactSales'
      AND i.name = N'IX_TS_FactSales_DateProduct'
)
    THROW 51422, N'Не найден индекс IX_TS_FactSales_DateProduct в TechStore_DWH.dbo.FactSales.', 1;

IF (SELECT COUNT(*) FROM TechStore.dbo.Customers) <> 15
    OR (SELECT COUNT(*) FROM TechStore.dbo.Products) <> 20
    OR (SELECT COUNT(*) FROM TechStore.dbo.Orders) <> 25
    OR (SELECT COUNT(*) FROM TechStore.dbo.OrderItems) <> 53
    OR (SELECT SUM(Quantity) FROM TechStore.dbo.OrderItems) <> 62
    OR (SELECT SUM(CAST(Quantity AS DECIMAL(18, 2)) * Price)
        FROM TechStore.dbo.OrderItems) <> 2279410.00
    THROW 51423, N'После ЛР № 4 изменились исходные данные OLTP.', 1;

IF (SELECT COUNT(*) FROM TechStore_DWH.dbo.DimCustomer) <> 15
    OR (SELECT COUNT(*) FROM TechStore_DWH.dbo.DimProduct) <> 20
    OR (SELECT COUNT(*) FROM TechStore_DWH.dbo.DimDate) <> 25
    OR (SELECT COUNT(*) FROM TechStore_DWH.dbo.FactSales) <> 53
    OR (SELECT SUM(Quantity) FROM TechStore_DWH.dbo.FactSales) <> 62
    OR (SELECT SUM(Amount) FROM TechStore_DWH.dbo.FactSales) <> 2279410.00
    OR (SELECT COUNT(*) FROM TechStore_DWH.mart.vw_SalesByMonthCategory) <> 40
    OR (SELECT COUNT(*) FROM TechStore_DWH.mart.vw_ProductPerformance) <> 20
    OR (SELECT COUNT(*) FROM TechStore_DWH.mart.vw_CustomerValue) <> 15
    OR (SELECT COUNT(*) FROM TechStore_DWH.mart.vw_SalesByCity) <> 10
    OR (SELECT SUM(UnitsSold) FROM TechStore_DWH.mart.vw_SalesByMonthCategory) <> 62
    OR (SELECT SUM(Revenue) FROM TechStore_DWH.mart.vw_SalesByMonthCategory) <> 2279410.00
    OR (SELECT SUM(UnitsSold) FROM TechStore_DWH.mart.vw_ProductPerformance) <> 62
    OR (SELECT SUM(Revenue) FROM TechStore_DWH.mart.vw_ProductPerformance) <> 2279410.00
    OR (SELECT SUM(UnitsPurchased) FROM TechStore_DWH.mart.vw_CustomerValue) <> 62
    OR (SELECT SUM(TotalSpent) FROM TechStore_DWH.mart.vw_CustomerValue) <> 2279410.00
    OR (SELECT SUM(UnitsSold) FROM TechStore_DWH.mart.vw_SalesByCity) <> 62
    OR (SELECT SUM(Revenue) FROM TechStore_DWH.mart.vw_SalesByCity) <> 2279410.00
    THROW 51424, N'После ЛР № 4 нарушены факты DWH или представления mart.', 1;


-- Достоверная проверка структуры индекса заказов (ровно два ключа).
USE TechStore;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes AS i
    JOIN sys.index_columns AS ic1
        ON ic1.object_id = i.object_id
       AND ic1.index_id = i.index_id
       AND ic1.key_ordinal = 1
    JOIN sys.columns AS c1
        ON c1.object_id = ic1.object_id
       AND c1.column_id = ic1.column_id
    JOIN sys.index_columns AS ic2
        ON ic2.object_id = i.object_id
       AND ic2.index_id = i.index_id
       AND ic2.key_ordinal = 2
    JOIN sys.columns AS c2
        ON c2.object_id = ic2.object_id
       AND c2.column_id = ic2.column_id
    WHERE i.object_id = OBJECT_ID(N'dbo.Orders', N'U')
      AND i.name = N'IX_TS_Orders_CustomerDate'
      AND c1.name = N'CustomerID'
      AND c2.name = N'OrderDate'
      AND (
          SELECT COUNT(*)
          FROM sys.index_columns AS ic
          WHERE ic.object_id = i.object_id
            AND ic.index_id = i.index_id
            AND ic.key_ordinal > 0
      ) = 2
)
    THROW 51425, N'Неверный порядок ключей IX_TS_Orders_CustomerDate: нужен CustomerID, OrderDate.', 1;
GO

-- Достоверная проверка индекса фактов: ключи и все три включённых столбца.
USE TechStore_DWH;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes AS i
    JOIN sys.index_columns AS ic1
        ON ic1.object_id = i.object_id
       AND ic1.index_id = i.index_id
       AND ic1.key_ordinal = 1
    JOIN sys.columns AS c1
        ON c1.object_id = ic1.object_id
       AND c1.column_id = ic1.column_id
    JOIN sys.index_columns AS ic2
        ON ic2.object_id = i.object_id
       AND ic2.index_id = i.index_id
       AND ic2.key_ordinal = 2
    JOIN sys.columns AS c2
        ON c2.object_id = ic2.object_id
       AND c2.column_id = ic2.column_id
    WHERE i.object_id = OBJECT_ID(N'dbo.FactSales', N'U')
      AND i.name = N'IX_TS_FactSales_DateProduct'
      AND c1.name = N'DateKey'
      AND c2.name = N'ProductKey'
      AND (
          SELECT COUNT(*)
          FROM sys.index_columns AS ic
          WHERE ic.object_id = i.object_id
            AND ic.index_id = i.index_id
            AND ic.key_ordinal > 0
      ) = 2
      AND (
          SELECT COUNT(DISTINCT c.name)
          FROM sys.index_columns AS ic
          JOIN sys.columns AS c
              ON c.object_id = ic.object_id
             AND c.column_id = ic.column_id
          WHERE ic.object_id = i.object_id
            AND ic.index_id = i.index_id
            AND ic.is_included_column = 1
            AND c.name IN (N'Quantity', N'Amount', N'OrderID')
      ) = 3
)
    THROW 51426, N'Неверный IX_TS_FactSales_DateProduct: ключи DateKey, ProductKey; INCLUDE Quantity, Amount, OrderID.', 1;
GO

-- Новое OLTP-представление не должно терять или удваивать строки.
-- Эталон: пять столбцов и ровно 25 заказов (все, без ограничения года).
USE TechStore;
GO

IF (SELECT COUNT(*) FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.vw_CustomerOrders', N'V')) <> 5
    OR (SELECT COUNT(*) FROM sys.columns
        WHERE object_id = OBJECT_ID(N'dbo.vw_CustomerOrders', N'V')
          AND name IN (N'OrderID', N'CustomerID', N'FirstName', N'LastName', N'OrderDate')) <> 5
    THROW 51431, N'vw_CustomerOrders: требуется ровно пять согласованных столбцов.', 1;
GO

IF (SELECT COUNT_BIG(*) FROM dbo.vw_CustomerOrders) <> 25
    THROW 51428, N'Представление vw_CustomerOrders должно возвращать 25 заказов.', 1;
GO

IF (SELECT COUNT_BIG(*) FROM dbo.vw_CustomerOrders
    WHERE CustomerID = 1
      AND OrderDate >= '20260101'
      AND OrderDate < '20270101') <> 3
    THROW 51429, N'VIEW: неверное количество заказов клиента № 1 за 2026 год.', 1;
GO

-- Сравнение с исходными таблицами в обе стороны.
-- Поскольку OrderID уникален, EXCEPT над всеми пятью столбцами
-- достаточен для контрольной задачи.
IF EXISTS (
    SELECT OrderID, CustomerID, FirstName, LastName, OrderDate
    FROM dbo.vw_CustomerOrders
    EXCEPT
    SELECT o.OrderID, o.CustomerID, c.FirstName, c.LastName, o.OrderDate
    FROM dbo.Orders AS o
    JOIN dbo.Customers AS c ON c.CustomerID = o.CustomerID
)
OR EXISTS (
    SELECT o.OrderID, o.CustomerID, c.FirstName, c.LastName, o.OrderDate
    FROM dbo.Orders AS o
    JOIN dbo.Customers AS c ON c.CustomerID = o.CustomerID
    EXCEPT
    SELECT OrderID, CustomerID, FirstName, LastName, OrderDate
    FROM dbo.vw_CustomerOrders
)
    THROW 51430, N'VIEW vw_CustomerOrders неэквивалентен соединению Orders и Customers.', 1;
GO

SELECT
    N'TechStore.dbo.vw_CustomerOrders' AS ViewName,
    (SELECT COUNT(*) FROM dbo.vw_CustomerOrders) AS RowsInView,
    (SELECT COUNT(*) FROM dbo.vw_CustomerOrders
     WHERE CustomerID = 1
       AND OrderDate >= '20260101'
       AND OrderDate < '20270101') AS Customer1In2026,
    N'OK' AS Status;
GO

SELECT
    N'IX_TS_Orders_CustomerDate' AS RequiredIndex,
    N'TechStore.dbo.Orders' AS ObjectName,
    N'OK — имя и структура проверены' AS Status
UNION ALL
SELECT
    N'IX_TS_FactSales_DateProduct',
    N'TechStore_DWH.dbo.FactSales',
    N'OK — имя и структура проверены';

SELECT
    (SELECT COUNT(*) FROM TechStore.dbo.Orders) AS OrdersRows,
    (SELECT COUNT(*) FROM TechStore_DWH.dbo.FactSales) AS FactRows,
    (SELECT SUM(Quantity) FROM TechStore_DWH.dbo.FactSales) AS Units,
    (SELECT CAST(SUM(Amount) AS DECIMAL(18, 2))
        FROM TechStore_DWH.dbo.FactSales) AS Revenue;

SELECT N'LAB04_READY_FOR_NEXT_LAB' AS Status;
