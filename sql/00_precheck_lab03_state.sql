/*
ЛР4 TechStore — входной контроль состояния после ЛР3.
Скрипт только читает данные. Ничего не создаёт и не удаляет.
Запускайте целиком в Microsoft SQL Server.
*/

IF DB_ID(N'TechStore') IS NULL
    THROW 51400, N'Не найдена база TechStore (OLTP).', 1;

IF DB_ID(N'TechStore_DWH') IS NULL
    THROW 51401, N'Не найдена база TechStore_DWH.', 1;

IF OBJECT_ID(N'TechStore.dbo.Customers', N'U') IS NULL
    OR OBJECT_ID(N'TechStore.dbo.Products', N'U') IS NULL
    OR OBJECT_ID(N'TechStore.dbo.Orders', N'U') IS NULL
    OR OBJECT_ID(N'TechStore.dbo.OrderItems', N'U') IS NULL
    THROW 51402, N'В TechStore не найдена одна из обязательных таблиц OLTP.', 1;

IF OBJECT_ID(N'TechStore_DWH.dbo.DimCustomer', N'U') IS NULL
    OR OBJECT_ID(N'TechStore_DWH.dbo.DimProduct', N'U') IS NULL
    OR OBJECT_ID(N'TechStore_DWH.dbo.DimDate', N'U') IS NULL
    OR OBJECT_ID(N'TechStore_DWH.dbo.FactSales', N'U') IS NULL
    THROW 51403, N'В TechStore_DWH не найдена одна из обязательных таблиц.', 1;

IF OBJECT_ID(N'TechStore_DWH.mart.vw_SalesByMonthCategory', N'V') IS NULL
    OR OBJECT_ID(N'TechStore_DWH.mart.vw_ProductPerformance', N'V') IS NULL
    OR OBJECT_ID(N'TechStore_DWH.mart.vw_CustomerValue', N'V') IS NULL
    OR OBJECT_ID(N'TechStore_DWH.mart.vw_SalesByCity', N'V') IS NULL
    THROW 51404, N'Не все четыре представления mart из ЛР № 3 созданы.', 1;

IF (SELECT COUNT_BIG(*) FROM TechStore.dbo.Customers) <> 15
    OR (SELECT COUNT_BIG(*) FROM TechStore.dbo.Products) <> 20
    OR (SELECT COUNT_BIG(*) FROM TechStore.dbo.Orders) <> 25
    OR (SELECT COUNT_BIG(*) FROM TechStore.dbo.OrderItems) <> 53
    THROW 51405, N'Количество строк OLTP не соответствует завершённой ЛР № 2/3.', 1;

IF (SELECT COUNT_BIG(*) FROM TechStore_DWH.dbo.DimCustomer) <> 15
    OR (SELECT COUNT_BIG(*) FROM TechStore_DWH.dbo.DimProduct) <> 20
    OR (SELECT COUNT_BIG(*) FROM TechStore_DWH.dbo.DimDate) <> 25
    OR (SELECT COUNT_BIG(*) FROM TechStore_DWH.dbo.FactSales) <> 53
    THROW 51406, N'Количество строк DWH не соответствует завершённой ЛР № 3.', 1;

IF (SELECT SUM(Quantity) FROM TechStore.dbo.OrderItems) <> 62
    OR (SELECT SUM(CAST(Quantity AS DECIMAL(18, 2)) * Price)
        FROM TechStore.dbo.OrderItems) <> 2279410.00
    OR (SELECT SUM(Quantity) FROM TechStore_DWH.dbo.FactSales) <> 62
    OR (SELECT SUM(Amount) FROM TechStore_DWH.dbo.FactSales) <> 2279410.00
    THROW 51407, N'Суммы OLTP и DWH не совпадают с контрольной точкой.', 1;

IF (SELECT COUNT_BIG(*) FROM TechStore_DWH.mart.vw_SalesByMonthCategory) <> 40
    OR (SELECT COUNT_BIG(*) FROM TechStore_DWH.mart.vw_ProductPerformance) <> 20
    OR (SELECT COUNT_BIG(*) FROM TechStore_DWH.mart.vw_CustomerValue) <> 15
    OR (SELECT COUNT_BIG(*) FROM TechStore_DWH.mart.vw_SalesByCity) <> 10
    THROW 51408, N'Количество строк в одном из VIEW схемы mart не соответствует ЛР № 3.', 1;

IF (SELECT SUM(UnitsSold) FROM TechStore_DWH.mart.vw_SalesByMonthCategory) <> 62
    OR (SELECT SUM(Revenue) FROM TechStore_DWH.mart.vw_SalesByMonthCategory) <> 2279410.00
    OR (SELECT SUM(UnitsSold) FROM TechStore_DWH.mart.vw_ProductPerformance) <> 62
    OR (SELECT SUM(Revenue) FROM TechStore_DWH.mart.vw_ProductPerformance) <> 2279410.00
    OR (SELECT SUM(UnitsPurchased) FROM TechStore_DWH.mart.vw_CustomerValue) <> 62
    OR (SELECT SUM(TotalSpent) FROM TechStore_DWH.mart.vw_CustomerValue) <> 2279410.00
    OR (SELECT SUM(UnitsSold) FROM TechStore_DWH.mart.vw_SalesByCity) <> 62
    OR (SELECT SUM(Revenue) FROM TechStore_DWH.mart.vw_SalesByCity) <> 2279410.00
    THROW 51409, N'Суммы одной из витрин mart не совпадают с эталоном ЛР № 3.', 1;

SELECT
    N'OLTP Customers / Products / Orders / OrderItems' AS CheckGroup,
    (SELECT COUNT(*) FROM TechStore.dbo.Customers) AS Customers,
    (SELECT COUNT(*) FROM TechStore.dbo.Products) AS Products,
    (SELECT COUNT(*) FROM TechStore.dbo.Orders) AS Orders,
    (SELECT COUNT(*) FROM TechStore.dbo.OrderItems) AS OrderItems;

SELECT
    N'DWH / март' AS CheckGroup,
    (SELECT COUNT(*) FROM TechStore_DWH.dbo.FactSales) AS FactSalesRows,
    (SELECT COUNT(*) FROM TechStore_DWH.mart.vw_SalesByMonthCategory) AS MonthCategoryRows,
    (SELECT COUNT(*) FROM TechStore_DWH.mart.vw_ProductPerformance) AS ProductRows,
    (SELECT COUNT(*) FROM TechStore_DWH.mart.vw_CustomerValue) AS CustomerRows,
    (SELECT COUNT(*) FROM TechStore_DWH.mart.vw_SalesByCity) AS CityRows,
    (SELECT SUM(Quantity) FROM TechStore_DWH.dbo.FactSales) AS Units,
    (SELECT CAST(SUM(Amount) AS DECIMAL(18, 2))
        FROM TechStore_DWH.dbo.FactSales) AS Revenue;

SELECT N'READY_FOR_LAB04' AS Status;
