-- ЧАСТЬ 2. Подзапросы, оконные функции и исторические цены. SQL Server 2019+.
-- Лучше начать с 01_ss_small.sql: контрольная сумма 952. Затем 02_ss_large.sql.
-- Включите Actual Execution Plan в SSMS через Ctrl+M.
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- КЕЙС 1. MAX(price) НЕ означает последнюю действовавшую цену.
SELECT MAX(price) AS wrong_max_price
FROM price_lab.items
WHERE item_id = 3001
  AND update_date <= '20260115';

-- SMALL: 120, а правильная историческая цена 90.
GO

-- КЕЙС 2. Окно: RN по дате каждой покупки.
SELECT
    o.order_id,
    i.update_date,
    i.price,
    ROW_NUMBER() OVER (
        PARTITION BY o.order_id
        ORDER BY i.update_date DESC
    ) AS rn
FROM price_lab.orders o
JOIN price_lab.items i
    ON i.item_id = o.item_id
   AND i.update_date <= o.order_date
WHERE o.order_id = 102
ORDER BY i.update_date DESC;
GO

-- ДОПОЛНЕНИЕ К КЕЙСУ 2: ранги, предыдущая цена и оконные агрегаты.
WITH scores AS (
    SELECT v.score
    FROM (VALUES (100), (90), (90), (70)) v(score)
)
SELECT
    score,
    ROW_NUMBER() OVER (ORDER BY score DESC) AS row_num,
    RANK() OVER (ORDER BY score DESC) AS rnk,
    DENSE_RANK() OVER (ORDER BY score DESC) AS dense_rnk
FROM scores;

SELECT
    item_id,
    update_date,
    price,
    LAG(price) OVER (
        PARTITION BY item_id
        ORDER BY update_date
    ) AS previous_price
FROM price_lab.items
WHERE item_id = 3001
ORDER BY update_date;

SELECT
    order_id,
    user_id,
    COUNT(*) OVER (PARTITION BY user_id) AS purchases_by_user,
    COUNT(*) OVER (
        PARTITION BY user_id
        ORDER BY order_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_purchases
FROM price_lab.orders
WHERE order_id BETWEEN 101 AND 112
ORDER BY user_id, order_id;
GO

-- КЕЙС 3 / РЕШЕНИЕ A — ROW_NUMBER(): та же бизнес-логика, что в PostgreSQL.
WITH ranked AS (
    SELECT
        o.order_id,
        i.price,
        ROW_NUMBER() OVER (
            PARTITION BY o.order_id
            ORDER BY i.update_date DESC
        ) AS rn
    FROM price_lab.orders o
    JOIN price_lab.items i
        ON i.item_id = o.item_id
       AND i.update_date <= o.order_date
    WHERE o.order_date < '20260202'
)
SELECT SUM(price) AS total_sales
FROM ranked
WHERE rn = 1;
GO

-- КЕЙС 4 / РЕШЕНИЕ B — DISTINCT ON отсутствует в SQL Server: DISTINCT ON — расширение PostgreSQL.
-- Для такой же бизнес-логики здесь используем Решение A или Решение C.

-- В фактическом плане SQL Server смотрим Actual Number of Executions правого доступа.
-- КЕЙС 5 / РЕШЕНИЕ C — LATERAL (PG) / APPLY (SQL Server). CROSS APPLY + TOP (1): зависимый поиск исторической цены.
SELECT SUM(p.price) AS total_sales
FROM price_lab.orders o
CROSS APPLY (
    SELECT TOP (1) i.price
    FROM price_lab.items i
    WHERE i.item_id = o.item_id
      AND i.update_date <= o.order_date
    ORDER BY i.update_date DESC
) p
WHERE o.order_date < '20260202';
GO

-- КЕЙС 6 / РЕШЕНИЕ D — скалярный коррелированный подзапрос.
SELECT SUM(x.price) AS total_sales
FROM (
    SELECT (
        SELECT TOP (1) i.price
        FROM price_lab.items i
        WHERE i.item_id = o.item_id
          AND i.update_date <= o.order_date
        ORDER BY i.update_date DESC
    ) AS price
    FROM price_lab.orders o
    WHERE o.order_date < '20260202'
) x
WHERE x.price IS NOT NULL;
GO

-- Меняем ровно одно условие эксперимента: индекс, а не бизнес-логику.
-- КЕЙС 7. Индекс-кандидат; затем повторить запросы из кейсов 3, 5, 6.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'price_lab.items')
      AND name = N'ix_items_latest'
)
    CREATE INDEX ix_items_latest
    ON price_lab.items(item_id, update_date DESC)
    INCLUDE(price);
GO

UPDATE STATISTICS price_lab.items;

-- Сравнивать actual operators, logical reads, time, а не только форму SQL.
GO

-- Проверяем: WITH помогает читать запрос, но сам по себе не гарантирует материализацию.
-- КЕЙС 8. Однократно используемый CTE как способ организации текста.
WITH filtered AS (
    SELECT
        order_id,
        item_id,
        order_date
    FROM price_lab.orders
    WHERE order_date < '20260202'
)
SELECT COUNT(*)
FROM filtered;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
