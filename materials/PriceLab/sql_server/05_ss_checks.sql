-- Контрольная точка после инициализации; не зависит от дополнительных индексов.
SELECT COUNT(*) AS items_rows
FROM price_lab.items;

SELECT COUNT(*) AS orders_rows
FROM price_lab.orders;

SELECT COUNT(*) AS cutoff_orders
FROM price_lab.orders
WHERE order_date < '20260202';

SELECT COUNT(*) AS join_rows
FROM price_lab.orders o
JOIN price_lab.items i
    ON i.item_id = o.item_id
   AND i.update_date <= o.order_date
WHERE o.order_date < '20260202';

SELECT COUNT(DISTINCT user_id) AS unique_users
FROM price_lab.orders;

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

-- SMALL: 12,12,11,19,9,952.
-- BIG: 2160,120000,104703,842888,3000,18725341.
