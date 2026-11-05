-- Контрольная точка: выполните после любой инициализации, не зависит от индексов.
SET search_path TO price_lab, public;

SELECT COUNT(*) AS items_rows
FROM items;

SELECT COUNT(*) AS orders_rows
FROM orders;

SELECT COUNT(*) AS cutoff_orders
FROM orders
WHERE order_date < DATE '2026-02-02';

SELECT COUNT(*) AS join_rows
FROM orders o
JOIN items i
    ON i.item_id = o.item_id
   AND i.update_date <= o.order_date
WHERE o.order_date < DATE '2026-02-02';

SELECT COUNT(DISTINCT user_id) AS unique_users
FROM orders;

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

-- SMALL: 12,12,11,19,9,952.
-- BIG: 2160,120000,104703,842888,3000,18725341.
