-- ЧАСТЬ 2. Дополнительные наблюдения: LATERAL, отсутствие цены, составной индекс.
-- PostgreSQL 17+. Выполняем ПОСЛЕ 01_pg_small.sql; затем при желании повторяем на BIG.
SET search_path TO price_lab, public;

-- ДОПОЛНЕНИЕ 1. Одна покупка -> ВСЕ её допустимые исторические цены.
-- Заказ 102: 2025-12-01 -> 120 и 2026-01-10 -> 90. JOIN вернёт две строки.
SELECT
    o.order_id,
    i.update_date,
    i.price
FROM orders AS o
JOIN items AS i
    ON i.item_id = o.item_id
   AND i.update_date <= o.order_date
WHERE o.order_id = 102
ORDER BY i.update_date DESC;

-- ДОПОЛНЕНИЕ 2. В зависимом FROM выбираем ОДНУ цену и ДВЕ колонки.
-- На заказе 102 получаем (2026-01-10, 90). ON TRUE не добавляет новых условий.
SELECT
    o.order_id,
    o.order_date,
    p.update_date AS price_date,
    p.price
FROM orders AS o
LEFT JOIN LATERAL (
    SELECT
        i.update_date,
        i.price
    FROM items AS i
    WHERE i.item_id = o.item_id
      AND i.update_date <= o.order_date
    ORDER BY i.update_date DESC
    LIMIT 1
) AS p ON TRUE
WHERE o.order_id IN (102, 111)
ORDER BY o.order_id;

-- SMALL: для 102 => 90; для 111 => NULL (первая цена товара 3004 позже покупки).
-- ДОПОЛНЕНИЕ 3. INNER против OUTER на покупке без действовавшей цены.
-- INNER исключит №111; OUTER (выше) сохранит её со значением NULL.
SELECT
    o.order_id,
    p.price
FROM orders AS o
JOIN LATERAL (
    SELECT i.price
    FROM items AS i
    WHERE i.item_id = o.item_id
      AND i.update_date <= o.order_date
    ORDER BY i.update_date DESC
    LIMIT 1
) AS p ON TRUE
WHERE o.order_id IN (102, 111)
ORDER BY o.order_id;

-- ДОПОЛНЕНИЕ 4. Показать формат строки плана и реальное loops на своей БД.
-- Значения зависят от малого/большого набора и выбранного оптимизатором плана.
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT
    o.order_id,
    p.price
FROM orders o
JOIN LATERAL (
    SELECT i.price
    FROM items i
    WHERE i.item_id = o.item_id
      AND i.update_date <= o.order_date
    ORDER BY i.update_date DESC
    LIMIT 1
) p ON TRUE
WHERE o.order_date < DATE '2026-02-02';

-- Важно: не ожидать обязательного Index Scan/Nested Loop; объясняем реально выбранный узел.
