-- ЧАСТЬ 2. Дополнительные наблюдения: APPLY, отсутствие цены, повторные поиски.
-- SQL Server 2019+. Выполняем ПОСЛЕ 01_ss_small.sql; затем при желании на BIG.
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- ДОПОЛНЕНИЕ 1. Одна покупка -> ВСЕ допустимые версии цены.
SELECT
    o.order_id,
    i.update_date,
    i.price
FROM price_lab.orders o
JOIN price_lab.items i
    ON i.item_id = o.item_id
   AND i.update_date <= o.order_date
WHERE o.order_id = 102
ORDER BY i.update_date DESC;
GO

-- ДОПОЛНЕНИЕ 2. OUTER APPLY возвращает две колонки и сохраняет №111.
-- Для 102 (2026-01-10, 90), для 111 (NULL, NULL): действовавшей цены нет.
SELECT
    o.order_id,
    o.order_date,
    p.update_date AS price_date,
    p.price
FROM price_lab.orders o
OUTER APPLY (
    SELECT TOP (1)
        i.update_date,
        i.price
    FROM price_lab.items i
    WHERE i.item_id = o.item_id
      AND i.update_date <= o.order_date
    ORDER BY i.update_date DESC
) p
WHERE o.order_id IN (102, 111)
ORDER BY o.order_id;
GO

-- ДОПОЛНЕНИЕ 3. CROSS APPLY исключит строку №111 без найденной цены.
SELECT
    o.order_id,
    p.price
FROM price_lab.orders o
CROSS APPLY (
    SELECT TOP (1) i.price
    FROM price_lab.items i
    WHERE i.item_id = o.item_id
      AND i.update_date <= o.order_date
    ORDER BY i.update_date DESC
) p
WHERE o.order_id IN (102, 111)
ORDER BY o.order_id;
GO

-- ДОПОЛНЕНИЕ 4. Включите Actual Execution Plan (Ctrl+M) и смотрите
-- Actual Number of Executions; возможно Nested Loops + Index Seek.
SELECT
    o.order_id,
    p.price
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

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
