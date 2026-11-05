-- ЧАСТЬ 1. Эффективная фильтрация и агрегирование. PostgreSQL 17+.
-- Для заметного сравнения запустите сначала 02_pg_large.sql (обновляет схему price_lab).
-- Выполняйте секции ПО ОЧЕРЕДИ; планы зависят от версии, статистики и среды.
SET search_path TO price_lab, public;

-- КЕЙС 1. SARGability: одинаковый результат, разные формы фильтра. Диапазон дат, сначала без дополнительного индекса.
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    order_id,
    item_id,
    order_date
FROM orders
WHERE EXTRACT(YEAR FROM order_date) = 2026
  AND EXTRACT(MONTH FROM order_date) = 1;

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    order_id,
    item_id,
    order_date
FROM orders
WHERE order_date >= DATE '2026-01-01'
  AND order_date < DATE '2026-02-01';

-- Только теперь создаём индекс. Логический результат обеих форм: 8175 строк (BIG).
CREATE INDEX IF NOT EXISTS ix_orders_date
ON orders (order_date);

ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    order_id,
    item_id,
    order_date
FROM orders
WHERE EXTRACT(YEAR FROM order_date) = 2026
  AND EXTRACT(MONTH FROM order_date) = 1;

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    order_id,
    item_id,
    order_date
FROM orders
WHERE order_date >= DATE '2026-01-01'
  AND order_date < DATE '2026-02-01';

-- КЕЙС 2. Размер результата: SELECT * против только нужных колонок.
-- Это не обещание ускорения: сравниваем ширину данных, чтения и нагрузку клиента.
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM orders
WHERE order_date >= DATE '2026-01-01'
  AND order_date < DATE '2026-02-01';

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    order_id,
    order_date
FROM orders
WHERE order_date >= DATE '2026-01-01'
  AND order_date < DATE '2026-02-01';

-- Отличаем логический запрос (уникальные значения) от физической реализации.
-- КЕЙС 3. DISTINCT и GROUP BY: один логический набор, возможны разные операторы.
EXPLAIN (ANALYZE, BUFFERS)
SELECT DISTINCT user_id
FROM orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT user_id
FROM orders
GROUP BY user_id;

-- Контроль: 3000 уникальных пользователей (BIG); порядок без ORDER BY не гарантирован.
SELECT COUNT(DISTINCT user_id) AS users_count
FROM orders;

-- КЕЙС 4. Агрегирование с сортировкой или хешированием.
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    item_id,
    COUNT(*) AS cnt
FROM orders
GROUP BY item_id;

CREATE INDEX IF NOT EXISTS ix_orders_item
ON orders (item_id);

ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    item_id,
    COUNT(*) AS cnt
FROM orders
GROUP BY item_id;

-- Индекс не гарантирует GroupAggregate; полное чтение + HashAggregate тоже возможно
-- КЕЙС 5. Опасность JOIN к истории цен: одна покупка порождает много строк.
-- Небольшой набор: 19 строк JOIN, наивная сумма 1867 вместо правильной 952.
-- Большой набор: 842888 строк JOIN до 02.02.2026.
SELECT
    COUNT(*) AS multiplied_rows,
    SUM(i.price) AS wrong_sum
FROM orders o
JOIN items i
    ON i.item_id = o.item_id
   AND i.update_date <= o.order_date
WHERE o.order_date < DATE '2026-02-02';

-- КЕЙС 6. Границы, математически равнозначные на DATE.
SELECT COUNT(*) AS january_2026
FROM orders
WHERE order_date >= DATE '2026-01-01'
  AND order_date < DATE '2026-02-01';

-- BIG: 8175; на TIMESTAMP полуоткрытый интервал надёжнее, чем <= '2026-01-31'
