/*
Демонстрационная база: IndexLab — SQL Server

Контрольные данные:
  Customers   = 30 000
  Products    = 10 000
  Orders      = 300 000
  OrderItems  = 900 000 (по три позиции на заказ)

  CustomerID = 47 -> ровно 120 000 заказов (40% таблицы)
  CustomerID = 48 -> ровно 9 заказов (редкое значение)

  Статусы заказов: Paid 85%, Pending 5%, Cancelled 6%, Shipped 4%.
  Даты заказов: 1 000 разных дат, по 300 заказов на каждую.

Зачем такое распределение:
  Клиент 48 помогает показать целевой поиск по индексу.
  Клиент 47 помогает показать, почему полный просмотр иногда выгоднее.
  По остальным полям мы будем создавать простые, составные и условные индексы.

Сначала выполняем весь файл целиком, затем проверяем контрольные запросы в конце.
При повторном запуске учебные объекты IndexLab создаются заново.
Не используйте эту команду пересоздания для базы с нужными вам данными.
*/

USE master;
GO

IF DB_ID(N'IndexLab') IS NOT NULL
BEGIN
    ALTER DATABASE IndexLab SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE IndexLab;
END;
GO

CREATE DATABASE IndexLab;
GO
USE IndexLab;
GO
SET NOCOUNT ON;
GO

/*
Шаг 1. Создаём четыре связанные таблицы.
Первичные ключи нужны для целостности данных.
Индекс по CustomerID в Orders пока специально НЕ создаём.
*/
CREATE TABLE dbo.Customers
(
    CustomerID int NOT NULL,
    FullName   nvarchar(100) NOT NULL,
    City       nvarchar(60) NOT NULL,
    CONSTRAINT PK_Customers PRIMARY KEY CLUSTERED (CustomerID)
);
GO

CREATE TABLE dbo.Products
(
    ProductID   int NOT NULL,
    ProductName nvarchar(100) NOT NULL,
    Category    nvarchar(60) NOT NULL,
    Price       decimal(12, 2) NOT NULL,
    CONSTRAINT PK_Products PRIMARY KEY CLUSTERED (ProductID),
    CONSTRAINT CK_Products_Price CHECK (Price >= 0)
);
GO

CREATE TABLE dbo.Orders
(
    OrderID     bigint NOT NULL,
    CustomerID  int NOT NULL,
    OrderDate   date NOT NULL,
    Status      varchar(20) NOT NULL,
    TotalAmount decimal(12, 2) NOT NULL,
    Channel     varchar(20) NOT NULL,
    Note        nvarchar(100) NULL,
    CONSTRAINT PK_Orders PRIMARY KEY CLUSTERED (OrderID),
    CONSTRAINT FK_Orders_Customers FOREIGN KEY (CustomerID) REFERENCES dbo.Customers(CustomerID),
    CONSTRAINT CK_Orders_Amount CHECK (TotalAmount >= 0)
);
GO

CREATE TABLE dbo.OrderItems
(
    OrderItemID bigint NOT NULL,
    OrderID     bigint NOT NULL,
    ProductID   int NOT NULL,
    Quantity    smallint NOT NULL,
    UnitPrice   decimal(12, 2) NOT NULL,
    CONSTRAINT PK_OrderItems PRIMARY KEY CLUSTERED (OrderItemID),
    CONSTRAINT FK_OrderItems_Orders FOREIGN KEY (OrderID) REFERENCES dbo.Orders(OrderID),
    CONSTRAINT FK_OrderItems_Products FOREIGN KEY (ProductID) REFERENCES dbo.Products(ProductID),
    CONSTRAINT CK_OrderItems_Quantity CHECK (Quantity > 0),
    CONSTRAINT CK_OrderItems_UnitPrice CHECK (UnitPrice >= 0)
);
GO

/*
Шаг 2. Готовим последовательность чисел для воспроизводимой генерации.
Одни и те же номера дают одинаковое количество строк и одинаковые значения.
*/
IF OBJECT_ID('tempdb..#N') IS NOT NULL DROP TABLE #N;

WITH D AS
(
    SELECT v.n
    FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) AS v(n)
)
SELECT CONVERT(bigint,
           1 + a.n + 10 * b.n + 100 * c.n
             + 1000 * d.n + 10000 * e.n + 100000 * f.n) AS n
INTO #N
FROM D AS a
CROSS JOIN D AS b
CROSS JOIN D AS c
CROSS JOIN D AS d
CROSS JOIN D AS e
CROSS JOIN D AS f
WHERE f.n < 3;

CREATE UNIQUE CLUSTERED INDEX CX_N ON #N(n);
GO

/*
Шаг 3. Создаём клиентов и товары.
Идентификаторы заполняем явно, чтобы все проверки получались одинаковыми.
*/
INSERT INTO dbo.Customers (CustomerID, FullName, City)
SELECT CONVERT(int, n),
       N'Клиент ' + CONVERT(nvarchar(20), n),
       CASE n % 5
           WHEN 0 THEN N'Москва'
           WHEN 1 THEN N'Казань'
           WHEN 2 THEN N'Омск'
           WHEN 3 THEN N'Самара'
           ELSE N'Уфа'
       END
FROM #N
WHERE n <= 30000;

INSERT INTO dbo.Products (ProductID, ProductName, Category, Price)
SELECT CONVERT(int, n),
       N'Товар ' + CONVERT(nvarchar(20), n),
       CASE n % 4
           WHEN 0 THEN N'Ноутбуки'
           WHEN 1 THEN N'Мониторы'
           WHEN 2 THEN N'Периферия'
           ELSE N'Сетевое оборудование'
       END,
       CONVERT(decimal(12, 2), (10000 + (n * 17) % 500000) / 100.0)
FROM #N
WHERE n <= 10000;
GO

/*
Шаг 4. Создаём заказы.
Первым 120 000 заказам назначаем клиента 47.
Девять заказов с номерами 299731–299739 назначаем клиенту 48.
Остальным заказам назначаем клиентов, кроме 47 и 48.
Таким образом мы не зависим от случайной генерации и не исправляем данные после вставки.
*/
INSERT INTO dbo.Orders
    (OrderID, CustomerID, OrderDate, Status, TotalAmount, Channel, Note)
SELECT n,
       CASE
           WHEN n <= 120000 THEN 47
           WHEN n BETWEEN 299731 AND 299739 THEN 48
           WHEN (n * 7919) % 29998 < 46 THEN CONVERT(int, (n * 7919) % 29998 + 1)
           ELSE CONVERT(int, (n * 7919) % 29998 + 3)
       END,
       DATEADD(day, CONVERT(int, n % 1000), CONVERT(date, '2023-01-01')),
       CASE
           WHEN mix.StatusSeed % 100 < 85 THEN 'Paid'
           WHEN mix.StatusSeed % 100 < 90 THEN 'Pending'
           WHEN mix.StatusSeed % 100 < 96 THEN 'Cancelled'
           ELSE 'Shipped'
       END,
       CONVERT(decimal(12, 2), (10000 + (n * 37) % 200000 * 10) / 100.0),
       CASE (n / 1000) % 4
           WHEN 0 THEN 'Web'
           WHEN 1 THEN 'Mobile'
           WHEN 2 THEN 'Store'
           ELSE 'Partner'
       END,
       CASE WHEN n % 23 = 0 THEN N'Приоритетная доставка' ELSE NULL END
FROM #N
CROSS APPLY (VALUES (
    CASE
        WHEN n % 1000 >= 731
            THEN 731 + ((n % 1000 - 731 + (n / 1000) * 37) % 269)
        ELSE (n % 1000 + (n / 1000) * 37) % 731
    END
)) AS mix(StatusSeed);
GO

/*
Шаг 5. Создаём по три позиции на каждый заказ.
В демонстрации количество товара в позиции равно 1.
Цена трёх позиций в сумме точно равна TotalAmount соответствующего заказа.
*/
INSERT INTO dbo.OrderItems
    (OrderItemID, OrderID, ProductID, Quantity, UnitPrice)
SELECT (o.OrderID - 1) * 3 + pos.ItemNo,
       o.OrderID,
       CONVERT(int, (o.OrderID * 17 + pos.ItemNo * 101) % 10000 + 1),
       CONVERT(smallint, 1),
       CONVERT(decimal(12, 2),
           (CASE WHEN pos.ItemNo < 3 THEN a.TotalCents / 3
                 ELSE a.TotalCents - 2 * (a.TotalCents / 3) END) / 100.0)
FROM dbo.Orders AS o
CROSS APPLY (VALUES (1), (2), (3)) AS pos(ItemNo)
CROSS APPLY (SELECT CONVERT(bigint, o.TotalAmount * 100) AS TotalCents) AS a;
GO

/*
Шаг 6. Обновляем статистику таблиц.
Она нужна СУБД, чтобы оценивать, сколько строк вернут запросы.
*/
UPDATE STATISTICS dbo.Customers WITH FULLSCAN;
UPDATE STATISTICS dbo.Products WITH FULLSCAN;
UPDATE STATISTICS dbo.Orders WITH FULLSCAN;
UPDATE STATISTICS dbo.OrderItems WITH FULLSCAN;
GO

/*
Контрольные запросы. Сначала проверяем цифры, только затем проводим демонстрацию.
Ожидаем 30 000 / 10 000 / 300 000 / 900 000 строк;
для клиентов 47 и 48 — соответственно 120 000 и 9 заказов;
для Paid / Pending / Cancelled / Shipped — 255 000 / 15 000 / 18 000 / 12 000;
по датам — 1 000 различных дат, по 300 заказов;
сумма позиций каждого заказа должна совпадать с TotalAmount.
*/
SELECT 'Customers' AS TableName, COUNT_BIG(*) AS RowsCount FROM dbo.Customers
UNION ALL SELECT 'Products', COUNT_BIG(*) FROM dbo.Products
UNION ALL SELECT 'Orders', COUNT_BIG(*) FROM dbo.Orders
UNION ALL SELECT 'OrderItems', COUNT_BIG(*) FROM dbo.OrderItems;

SELECT CustomerID, COUNT_BIG(*) AS OrdersCount
FROM dbo.Orders
WHERE CustomerID IN (47, 48)
GROUP BY CustomerID
ORDER BY CustomerID;

SELECT Status, COUNT_BIG(*) AS OrdersCount
FROM dbo.Orders
GROUP BY Status
ORDER BY Status;

SELECT COUNT(DISTINCT OrderDate) AS DifferentDates,
       MIN(DailyCount) AS MinimumPerDate,
       MAX(DailyCount) AS MaximumPerDate
FROM (SELECT OrderDate, COUNT_BIG(*) AS DailyCount
      FROM dbo.Orders GROUP BY OrderDate) AS x;

SELECT COUNT_BIG(*) AS RareAmountCount
FROM dbo.Orders
WHERE TotalAmount = 4665.80;

SELECT COUNT_BIG(*) AS PendingFrequentClientFrom2025
FROM dbo.Orders
WHERE Status = 'Pending' AND CustomerID = 47 AND OrderDate >= '2025-01-01';

SELECT COUNT_BIG(*) AS OrdersWithWrongTotal
FROM dbo.Orders AS o
JOIN (SELECT OrderID, SUM(CONVERT(decimal(18, 2), Quantity) * UnitPrice) AS SumItems
      FROM dbo.OrderItems GROUP BY OrderID) AS i ON i.OrderID = o.OrderID
WHERE i.SumItems <> o.TotalAmount;
GO

DROP TABLE IF EXISTS #N;
GO
