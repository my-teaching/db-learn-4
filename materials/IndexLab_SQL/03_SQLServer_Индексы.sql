/*
IndexLab — практическая демонстрация индексов. Занятие 1.

Выполняем кейсы по порядку, небольшими блоками.
У каждого кейса одна схема: вопрос -> создаём индекс -> выполняем запрос -> читаем план.
Наша цель — понять, почему выбран именно этот путь, а не добиваться любого оператора силой.

Перед началом должна быть выполнена инициализация IndexLab.
Этот файл можно запускать повторно: вначале убираются созданные ранее учебные индексы.
*/

USE IndexLab;
GO
SET NOCOUNT ON;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

/*
Подготовка практики.

Удаляем только дополнительные учебные индексы; первичные ключи не трогаем.
Это позволяет начать с одного и того же исходного состояния.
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
Практика 1. Кейс 0. Поиск без дополнительного индекса.

Ищем девять заказов клиента 48. Индекса по CustomerID ещё нет.
Смотрим, как СУБД читает таблицу, несмотря на малый результат.
Первичный ключ OrderID НЕ помогает напрямую отбирать по CustomerID.
*/
SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48;
GO

/*
Практика 1. Кейс 1. Индекс создан, но результат слишком большой.

Создаём простой индекс по CustomerID и запрашиваем клиента 47.
Он встречается в 120 000 из 300 000 строк (40%).
Сравниваем два возможных пути: использовать индекс и затем обращаться за другими
колонками либо один раз прочитать основную таблицу.
Индекс существует, но полный просмотр может оказаться дешевле.
*/
CREATE INDEX IX_Orders_CustomerID ON dbo.Orders(CustomerID);
GO

SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 47;
GO

/*
Практика 1. Кейс 2. Тот же индекс для редкого клиента.

Снова ищем клиента 48: теперь подходящих строк всего девять.
Ожидаем, что точечный поиск по индексу окажется выгоднее полного просмотра.
Для дополнительных колонок ещё может потребоваться чтение основной строки.
*/
SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48;
GO

/*
Практика 1. Кейс 3. Простой индекс по дате.

Проверим поиск заказов за 1 января 2025 года.
На каждую дату приходится ровно 300 заказов из 300 000.
Это второй независимый пример обычного индекса — уже не по CustomerID.
*/
CREATE INDEX IX_Orders_OrderDate ON dbo.Orders(OrderDate);
GO

SELECT OrderID, CustomerID, OrderDate, Status
FROM dbo.Orders
WHERE OrderDate = '2025-01-01';
GO

/*
Практика 1. Кейс 4. Простой индекс по сумме.

Проверим значение 4665.80: во всей таблице оно встречается ровно два раза.
Здесь индекс ищет уже не клиента и не дату, а конкретную сумму заказа.
*/
CREATE INDEX IX_Orders_TotalAmount ON dbo.Orders(TotalAmount);
GO

SELECT OrderID, CustomerID, TotalAmount
FROM dbo.Orders
WHERE TotalAmount = 4665.80;
GO

/*
Практика 1. Кейс 5. INCLUDE: данные для ответа внутри индекса.

Узкий индекс помогает найти строки, но не хранит все запрошенные колонки.
Сначала смотрим дополнительное чтение основной таблицы.
Затем создаём покрывающий индекс: значения в INCLUDE помогают вернуть результат,
не меняя порядок ключей дерева.
В SQL Server OrderID входит в дополнительный индекс как адрес строки.
В PostgreSQL order_id для полного покрытия добавляем в INCLUDE явно;
проверка видимости всё ещё может потребовать доступ к основной таблице.
*/
SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48;
GO

DROP INDEX IX_Orders_CustomerID ON dbo.Orders;
GO
CREATE INDEX IX_Orders_Customer_Cover
ON dbo.Orders(CustomerID)
INCLUDE (OrderDate, Status, TotalAmount);
GO

SELECT OrderID, CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48;
GO

/*
Практика 1. Кейс 6. Составной индекс и порядок колонок.

Ищем клиента 48 и заказы начиная с 1 января 2025 года.
Сравниваем (OrderDate, CustomerID) и (CustomerID, OrderDate).
При равенстве по клиенту и диапазоне дат второй порядок естественнее:
сначала находим клиента, потом ограничиваем его даты.
Проверяем не только имя оператора, но и условие поиска в плане.
*/
DROP INDEX IX_Orders_Customer_Cover ON dbo.Orders;
DROP INDEX IX_Orders_OrderDate ON dbo.Orders;
DROP INDEX IX_Orders_TotalAmount ON dbo.Orders;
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
Практика 1. Кейс 7. Составной индекс вместе с INCLUDE.

Теперь используем два ключа поиска и добавляем колонки для вывода.
Проверяем, сократились ли дополнительные обращения к основной таблице.
Поиск задают ключи; INCLUDE хранит полезные для ответа значения.
*/
DROP INDEX IX_Orders_CustomerDate ON dbo.Orders;
GO
CREATE INDEX IX_Orders_CustomerDate_Cover
ON dbo.Orders(CustomerID, OrderDate)
INCLUDE (Status, TotalAmount);
GO

SELECT CustomerID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 48 AND OrderDate >= '2025-01-01';
GO

/*
Практика 1. Кейс 8. Фильтрованный (частичный) индекс.

Нужны только заказы со статусом Pending конкретного клиента начиная с 2025 года.
Создаём индекс, куда попадают только строки Pending; другие статусы не входят.
Для данного условия ожидаем ровно 1 800 подходящих строк.
Такой индекс полезен не для всех запросов, а для подходящего подмножества.
*/
DROP INDEX IX_Orders_CustomerDate_Cover ON dbo.Orders;
GO
CREATE INDEX IX_Orders_Pending_CustomerDate
ON dbo.Orders(CustomerID, OrderDate)
INCLUDE (TotalAmount)
WHERE Status = 'Pending';
GO

SELECT CustomerID, OrderDate, TotalAmount
FROM dbo.Orders
WHERE Status = 'Pending' AND CustomerID = 47 AND OrderDate >= '2025-01-01';
GO

/*
Финальный контроль.

Смотрим, какие индексы созданы на Orders после всех кейсов.
Наличие индекса само по себе не гарантирует его выбор оптимизатором.
*/
SELECT name, type_desc, has_filter, filter_definition
FROM sys.indexes
WHERE object_id = OBJECT_ID(N'dbo.Orders')
ORDER BY index_id;
GO
