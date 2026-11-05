-- ЧАСТЬ 2. Подзапросы, оконные функции и исторические цены. PostgreSQL 17+.
-- Лучше начать с 01_pg_small.sql: контрольная сумма 952. Затем 02_pg_large.sql.
SET search_path TO price_lab, public;

-- КЕЙС 1. Ошибка: MAX(price) — самая дорогая цена, а не последняя по дате.
SELECT MAX(price) AS wrong_max_price
FROM items
WHERE item_id = 3001
  AND update_date <= DATE '2026-01-15';

-- SMALL: 120; правильно: 90.
-- КЕЙС 2. Оконная функция: строки не схлопываются, а получают номер/значение.
SELECT
    o.order_id,
    i.update_date,
    i.price,
    ROW_NUMBER() OVER (
        PARTITION BY o.order_id
        ORDER BY i.update_date DESC
    ) AS rn
FROM orders o
JOIN items i
    ON i.item_id = o.item_id
   AND i.update_date <= o.order_date
WHERE o.order_id = 102
ORDER BY i.update_date DESC;

-- SMALL: цена 90 получает rn=1, цена 120 rn=2.
-- ДОПОЛНЕНИЕ К КЕЙСУ 2: ранги, предыдущая цена и оконные агрегаты.
WITH scores (score) AS (
    VALUES
        (100),
        (90),
        (90),
        (70)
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
FROM items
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
FROM orders
WHERE order_id BETWEEN 101 AND 112
ORDER BY user_id, order_id;

-- На BIG этот диапазон существует, но номера 101..112 уже другие данные; пример запускается и там.
-- КЕЙС 3 / РЕШЕНИЕ A — ROW_NUMBER(): одна действовавшая цена на заказ.
EXPLAIN (ANALYZE, BUFFERS)
WITH ranked AS (
    SELECT
        o.order_id,
        i.price,
        ROW_NUMBER() OVER (
            PARTITION BY o.order_id
            ORDER BY i.update_date DESC
        ) AS rn
    FROM orders o
    JOIN items i
        ON i.item_id = o.item_id
       AND i.update_date <= o.order_date
    WHERE o.order_date < DATE '2026-02-02'
)
SELECT SUM(price) AS total_sales
FROM ranked
WHERE rn = 1;

-- КЕЙС 4 / РЕШЕНИЕ B — DISTINCT ON (только PostgreSQL): DISTINCT ON оставляет первую строку ГРУППЫ,
-- ORDER BY выбирает нужную, а не гарантирует уникальную сортировку по всей таблице.
EXPLAIN (ANALYZE, BUFFERS)
SELECT SUM(price) AS total_sales
FROM (
    SELECT DISTINCT ON (o.order_id)
        o.order_id,
        i.price
    FROM orders o
    JOIN items i
        ON i.item_id = o.item_id
       AND i.update_date <= o.order_date
    WHERE o.order_date < DATE '2026-02-02'
    ORDER BY
        o.order_id,
        i.update_date DESC
) p;

-- КЕЙС 5 / РЕШЕНИЕ C — LATERAL (PG) / APPLY (SQL Server). Зависимый поиск: JOIN LATERAL = для каждой покупки искать одну цену.
EXPLAIN (ANALYZE, BUFFERS)
SELECT SUM(p.price) AS total_sales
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

-- В возможном плане Nested Loop найдите внутренний Index Scan и значение loops.
-- loops=число запусков узла; rows и actual time усредняются на один запуск.
-- Большое loops не означает автоматически медленный запрос.
-- КЕЙС 6 / РЕШЕНИЕ D — скалярный коррелированный подзапрос: те же бизнес-правила.
EXPLAIN (ANALYZE, BUFFERS)
SELECT SUM(price) AS total_sales
FROM (
    SELECT (
        SELECT i.price
        FROM items i
        WHERE i.item_id = o.item_id
          AND i.update_date <= o.order_date
        ORDER BY i.update_date DESC
        LIMIT 1
    ) AS price
    FROM orders o
    WHERE o.order_date < DATE '2026-02-02'
) x
WHERE x.price IS NOT NULL;

-- Меняем ровно одно условие эксперимента: индекс, а не бизнес-логику.
-- КЕЙС 7. Индекс-кандидат; повторить кейсы 3–6 после него и сравнить метрики.
CREATE INDEX IF NOT EXISTS ix_items_latest
ON items (item_id, update_date DESC)
INCLUDE (price);

ANALYZE items;

-- ВАЖНО: индекс создаём после исходного измерения. PostgreSQL Index Only Scan не гарантирован.
-- Показатель loops и actual rows PostgreSQL обычно на одно выполнение узла.
-- Проверяем: WITH помогает читать запрос, но сам по себе не гарантирует материализацию.
-- КЕЙС 8. CTE для читаемости; однократно используемый простой CTE часто встраивается.
EXPLAIN (ANALYZE, BUFFERS)
WITH filtered AS (
    SELECT
        order_id,
        item_id,
        order_date
    FROM orders
    WHERE order_date < DATE '2026-02-02'
)
SELECT COUNT(*)
FROM filtered;

-- Наличие WITH само по себе не является ускорением.
