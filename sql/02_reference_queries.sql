/*
ЛР № 4 — три исходных запроса для исследования.
Все запросы только читают данные. Каждый запрос запускается отдельно,
включая соответствующий USE. План до изменений сохраните заранее.
Для logical reads откройте вкладку Messages.
*/

-- Задание 1. OLTP: заказы выбранного клиента за календарный 2026 год.
USE TechStore;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT
    o.OrderID,
    o.CustomerID,
    o.OrderDate
FROM dbo.Orders AS o
WHERE o.CustomerID = 1
  AND o.OrderDate >= '20260101'
  AND o.OrderDate < '20270101'
ORDER BY
    o.OrderDate,
    o.OrderID;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO


-- Задание 2. DWH: мартовская выручка по категориям через VIEW ЛР № 3.
USE TechStore_DWH;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT
    v.[Year],
    v.MonthNumber,
    v.Category,
    v.UnitsSold,
    v.Revenue
FROM mart.vw_SalesByMonthCategory AS v
WHERE v.[Year] = 2026
  AND v.MonthNumber = 3
ORDER BY
    v.Revenue DESC,
    v.Category;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO


-- Задание 3. OLTP: исходный вариант с функцией над датой.
-- После этого создайте VIEW, затем перепишите запрос через VIEW
-- с диапазоном дат и сравните два результирующих набора.
USE TechStore;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT
    o.OrderID,
    o.CustomerID,
    c.FirstName,
    c.LastName,
    o.OrderDate
FROM dbo.Orders AS o
JOIN dbo.Customers AS c
    ON c.CustomerID = o.CustomerID
WHERE o.CustomerID = 1
  AND YEAR(o.OrderDate) = 2026
ORDER BY
    o.OrderDate,
    o.OrderID;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
