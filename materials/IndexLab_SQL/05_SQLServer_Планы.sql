/*
IndexLab — планы выполнения и проверка индексов. Занятие 2.

Используем те же четыре таблицы и те же распределения, что на занятии по индексам.
Перед запуском заново выполните файл инициализации своей СУБД.
Это важно: тогда старые учебные индексы не повлияют на сравнение.

В каждом кейсе читаем план и отвечаем на три вопроса:
  Как СУБД получила строки? Сколько строк ожидала? Что сделала дальше?
В реальном оптимизаторе точное название оператора не гарантируется.
Мы сравниваем причины и фактический план, а не стараемся угадать одну иконку.
*/

USE IndexLab;
GO
SET NOCOUNT ON;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

/*
Подготовка второй практики.

Начинаем без дополнительных индексов, чтобы каждый опыт был воспроизводимым.
Первичные ключи и внешние ключи остаются на месте.
*/
DROP INDEX IF EXISTS IX_Orders_CustomerID ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_OrderDate ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_TotalAmount ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Customer_Cover ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_DateCustomer ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_CustomerDate ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_CustomerDate_Cover ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Pending_CustomerDate ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Status ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Channel ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Amount_Write ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Status_Write ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Channel_Write ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Customer_Group ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Date_Order_Cover ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_OrderDate_Sarg ON dbo.Orders;
GO

/*
Практика 2. Кейс 1. Редкий и частый клиент — два разных плана.

Один и тот же индекс. Первый запрос возвращает 9 строк, второй — 120 000.
Сравниваем способ доступа, оценку строк и фактическое количество.
Объясняем, почему выгодность индекса зависит от доли результата.
*/
CREATE INDEX IX_Orders_CustomerID ON dbo.Orders(CustomerID);
GO

SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48;
GO

SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 47;
GO

/*
Практика 2. Кейс 2. Дополнительное чтение строк и INCLUDE.

Сначала узкий индекс только по CustomerID, затем покрывающий индекс.
План помогает увидеть, нужны ли дополнительные обращения к основным строкам.
На SQL Server ищем Key Lookup, на PostgreSQL смотрим доступ к heap или Index Only Scan.
В SQL Server OrderID уже служит адресом строки в индексе;
в PostgreSQL его отдельно включаем для полного покрытия.
INCLUDE не меняет порядок поиска в дереве.
*/
SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48;
GO

DROP INDEX IX_Orders_CustomerID ON dbo.Orders;
GO
CREATE INDEX IX_Orders_Customer_Cover
ON dbo.Orders(CustomerID) INCLUDE (OrderDate, Status, TotalAmount);
GO

SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48;
GO

/*
Практика 2. Кейс 3. Неподходящий и подходящий порядок составного индекса.

Сравниваем два индекса для одного и того же запроса.
Сначала сортировка ключей по дате, затем по клиенту; потом наоборот.
Нас интересует, как меняется доступный диапазон поиска.
*/
DROP INDEX IX_Orders_Customer_Cover ON dbo.Orders;
GO
CREATE INDEX IX_Orders_DateCustomer ON dbo.Orders(OrderDate, CustomerID);
GO

SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48 AND OrderDate >= '2025-01-01';
GO

DROP INDEX IX_Orders_DateCustomer ON dbo.Orders;
GO
CREATE INDEX IX_Orders_CustomerDate ON dbo.Orders(CustomerID, OrderDate);
GO

SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48 AND OrderDate >= '2025-01-01';
GO

/*
Практика 2. Кейс 4. Индекс может помочь ORDER BY.

Запрашиваем первые 100 заказов по дате и номеру заказа.
До подходящего индекса плану может понадобиться явная сортировка.
После создания индекса нужный порядок может поступать прямо из дерева.
Учитываем не только Sort, но и чтение строк для вывода.
*/
DROP INDEX IX_Orders_CustomerDate ON dbo.Orders;
GO

SELECT TOP (100) OrderID, OrderDate, CustomerID, Status, TotalAmount
FROM dbo.Orders
ORDER BY OrderDate, OrderID;
GO

CREATE INDEX IX_Orders_Date_Order_Cover
ON dbo.Orders(OrderDate, OrderID)
INCLUDE (CustomerID, Status, TotalAmount);
GO

SELECT TOP (100) OrderID, OrderDate, CustomerID, Status, TotalAmount
FROM dbo.Orders
ORDER BY OrderDate, OrderID;
GO

/*
Практика 2. Кейс 5. Индекс может помочь GROUP BY.

Группируем заказы клиентов от 100 до 1 000.
Индекс по CustomerID может дать строки в порядке группировки.
Сравниваем способ агрегирования и наличие сортировки.
Индекс не обязан ускорять каждую группировку.
*/
DROP INDEX IX_Orders_Date_Order_Cover ON dbo.Orders;
GO

SELECT CustomerID, COUNT_BIG(*) AS OrdersCount
FROM dbo.Orders
WHERE CustomerID BETWEEN 100 AND 1000
GROUP BY CustomerID
ORDER BY CustomerID;
GO

CREATE INDEX IX_Orders_Customer_Group ON dbo.Orders(CustomerID);
GO

SELECT CustomerID, COUNT_BIG(*) AS OrdersCount
FROM dbo.Orders
WHERE CustomerID BETWEEN 100 AND 1000
GROUP BY CustomerID
ORDER BY CustomerID;
GO

/*
Практика 2. Кейс 6. Дополнительные индексы нужно обслуживать при записи.

Дважды вставляем один и тот же учебный заказ в транзакции и сразу откатываем.
Сначала дополнительных индексов нет, затем добавляем несколько.
Сравниваем операции записи и затраты на обслуживание структур.
Миллисекунды двух запусков сами по себе не являются строгим измерением.
*/
DROP INDEX IX_Orders_Customer_Group ON dbo.Orders;
GO

BEGIN TRANSACTION;
    INSERT INTO dbo.Orders
        (OrderID, CustomerID, OrderDate, Status, TotalAmount, Channel, Note)
    VALUES (900001, 48, '2025-02-01', 'Pending', 999.99, 'Web', N'Демонстрация');
ROLLBACK TRANSACTION;
GO

CREATE INDEX IX_Orders_Status_Write ON dbo.Orders(Status);
CREATE INDEX IX_Orders_Channel_Write ON dbo.Orders(Channel);
CREATE INDEX IX_Orders_Amount_Write ON dbo.Orders(TotalAmount);
GO

BEGIN TRANSACTION;
    INSERT INTO dbo.Orders
        (OrderID, CustomerID, OrderDate, Status, TotalAmount, Channel, Note)
    VALUES (900001, 48, '2025-02-01', 'Pending', 999.99, 'Web', N'Демонстрация');
ROLLBACK TRANSACTION;
GO

/*
Практика 2. Кейс 7. Условие поиска и SARGability.

SARGability — возможность использовать условие для целевого поиска по ключу индекса.
Сравниваем два способа выбрать заказы за январь 2025 года.
Сначала применяем функции к колонке даты: YEAR() и MONTH() либо их аналог.
Затем задаём диапазон: с 1 января включительно до 1 февраля исключительно.
Ищем в плане отличие чтения индекса подряд от поиска по диапазону.
*/
DROP INDEX IX_Orders_Status_Write ON dbo.Orders;
DROP INDEX IX_Orders_Channel_Write ON dbo.Orders;
DROP INDEX IX_Orders_Amount_Write ON dbo.Orders;
GO
CREATE INDEX IX_Orders_OrderDate_Sarg ON dbo.Orders(OrderDate);
GO

SELECT COUNT_BIG(*) AS JanuaryOrders
FROM dbo.Orders
WHERE YEAR(OrderDate) = 2025 AND MONTH(OrderDate) = 1;
GO

SELECT COUNT_BIG(*) AS JanuaryOrders
FROM dbo.Orders
WHERE OrderDate >= '2025-01-01' AND OrderDate < '2025-02-01';
GO

/*
Итог занятия.

Если план использует Scan, это ещё не ошибка.
Сначала выясняем долю строк, состав индекса, нужные колонки и оценку количества.
Затем решаем, действительно ли стоит создавать или менять индекс.
*/
SELECT COUNT_BIG(*) AS JanuaryOrders
FROM dbo.Orders
WHERE OrderDate >= '2025-01-01' AND OrderDate < '2025-02-01';
GO
