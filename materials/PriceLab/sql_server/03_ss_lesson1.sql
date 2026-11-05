-- ЧАСТЬ 1. Эффективная фильтрация и агрегирование. SQL Server 2019+.
-- Для заметного сравнения запустите сначала 02_ss_large.sql (обновляет схему price_lab).
-- В SSMS Ctrl+M включит ФАКТИЧЕСКИЙ план выполнения при запуске.
-- Выполняйте секции ПО ОЧЕРЕДИ; оператор плана нельзя гарантировать заранее.
SET NOCOUNT ON;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- КЕЙС 1. SARGability: одинаковый результат, разные формы фильтра. Сравнить неудачную форму предиката и полуоткрытый диапазон.
SELECT
    order_id,
    item_id,
    order_date
FROM price_lab.orders
WHERE YEAR(order_date) = 2026
  AND MONTH(order_date) = 1;

SELECT
    order_id,
    item_id,
    order_date
FROM price_lab.orders
WHERE order_date >= '20260101'
  AND order_date < '20260201';

-- Обе формы возвращают 8175 строк на BIG.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'price_lab.orders')
      AND name = N'ix_orders_date'
)
    CREATE INDEX ix_orders_date ON price_lab.orders(order_date);
GO

UPDATE STATISTICS price_lab.orders;

SELECT
    order_id,
    item_id,
    order_date
FROM price_lab.orders
WHERE YEAR(order_date) = 2026
  AND MONTH(order_date) = 1;

SELECT
    order_id,
    item_id,
    order_date
FROM price_lab.orders
WHERE order_date >= '20260101'
  AND order_date < '20260201';
GO

-- КЕЙС 2. Нужные колонки вместо SELECT *: сопоставить output width, reads, передачу клиенту.
SELECT *
FROM price_lab.orders
WHERE order_date >= '20260101'
  AND order_date < '20260201';

SELECT
    order_id,
    order_date
FROM price_lab.orders
WHERE order_date >= '20260101'
  AND order_date < '20260201';
GO

-- Отличаем логический запрос (уникальные значения) от физической реализации.
-- КЕЙС 3. DISTINCT против GROUP BY. Сравните Hash Match / Stream Aggregate / Sort.
SELECT DISTINCT user_id
FROM price_lab.orders;

SELECT user_id
FROM price_lab.orders
GROUP BY user_id;

SELECT COUNT(DISTINCT user_id) AS users_count
FROM price_lab.orders;

-- BIG: 3000.
GO

-- КЕЙС 4. Агрегация и влияние доступного порядка.
SELECT
    item_id,
    COUNT(*) AS cnt
FROM price_lab.orders
GROUP BY item_id;

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'price_lab.orders')
      AND name = N'ix_orders_item'
)
    CREATE INDEX ix_orders_item ON price_lab.orders(item_id);
GO

UPDATE STATISTICS price_lab.orders;

SELECT
    item_id,
    COUNT(*) AS cnt
FROM price_lab.orders
GROUP BY item_id;

-- Оптимизатор может оставить Hash Match вместо Stream Aggregate.
GO

-- КЕЙС 5. JOIN с историей размножает строки и портит наивную SUM.
SELECT
    COUNT(*) AS multiplied_rows,
    SUM(i.price) AS wrong_sum
FROM price_lab.orders o
JOIN price_lab.items i
    ON i.item_id = o.item_id
   AND i.update_date <= o.order_date
WHERE o.order_date < '20260202';

-- SMALL: 19 и 1867; BIG: 842888 строк JOIN.
GO

-- КЕЙС 6. Контроль диапазона.
SELECT COUNT(*) AS january_2026
FROM price_lab.orders
WHERE order_date >= '20260101'
  AND order_date < '20260201';

-- BIG: 8175.
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
