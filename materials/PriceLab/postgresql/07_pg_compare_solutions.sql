-- ЧАСТЬ 2. Контроль: все четыре корректных решения должны дать одну сумму.
-- PostgreSQL 17+, после загрузки SMALL или BIG. Выводит четыре суммы и булев флаг.
SET search_path TO price_lab, public;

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
),
a AS (
    SELECT SUM(price) AS total
    FROM ranked
    WHERE rn = 1
),
b AS (
    SELECT SUM(price) AS total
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
    ) x
),
c AS (
    SELECT SUM(p.price) AS total
    FROM orders o
    JOIN LATERAL (
        SELECT i.price
        FROM items i
        WHERE i.item_id = o.item_id
          AND i.update_date <= o.order_date
        ORDER BY i.update_date DESC
        LIMIT 1
    ) p ON TRUE
    WHERE o.order_date < DATE '2026-02-02'
),
d AS (
    SELECT SUM(price) AS total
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
    WHERE price IS NOT NULL
)
SELECT
    a.total AS a_row_number,
    b.total AS b_distinct_on,
    c.total AS c_lateral,
    d.total AS d_scalar,
    (a.total = b.total AND b.total = c.total AND c.total = d.total) AS all_equal
FROM a
CROSS JOIN b
CROSS JOIN c
CROSS JOIN d;

-- SMALL: 952,952,952,952,true. BIG: 18725341 x4,true.
