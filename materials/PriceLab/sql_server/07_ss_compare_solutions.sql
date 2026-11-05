-- ЧАСТЬ 2. Контроль: решения A/C/D должны дать одну сумму.
-- SQL Server 2019+. У DISTINCT ON нет прямого аналога в SQL Server.
;WITH ranked AS (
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
),
a AS (
    SELECT SUM(price) AS total
    FROM ranked
    WHERE rn = 1
),
c AS (
    SELECT SUM(p.price) AS total
    FROM price_lab.orders o
    CROSS APPLY (
        SELECT TOP (1) i.price
        FROM price_lab.items i
        WHERE i.item_id = o.item_id
          AND i.update_date <= o.order_date
        ORDER BY i.update_date DESC
    ) p
    WHERE o.order_date < '20260202'
),
d AS (
    SELECT SUM(price) AS total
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
    WHERE price IS NOT NULL
)
SELECT
    a.total AS a_row_number,
    c.total AS c_cross_apply,
    d.total AS d_scalar,
    CASE
        WHEN a.total = c.total AND c.total = d.total THEN 1
        ELSE 0
    END AS all_equal
FROM a
CROSS JOIN c
CROSS JOIN d;
GO

-- SMALL: 952,952,952,1. BIG: 18725341 x3,1.
