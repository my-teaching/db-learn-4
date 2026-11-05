-- PriceLab: учебный демонстрационный стенд
-- Данные ниже полностью синтетические, предназначены для повторяемого обучения.
-- ВНИМАНИЕ: запуск инициализации удаляет и пересоздаёт ТОЛЬКО схему price_lab.

IF SCHEMA_ID(N'price_lab') IS NOT NULL
BEGIN
    IF OBJECT_ID(N'price_lab.orders', N'U') IS NOT NULL
        DROP TABLE price_lab.orders;

    IF OBJECT_ID(N'price_lab.items', N'U') IS NOT NULL
        DROP TABLE price_lab.items;

    EXEC(N'DROP SCHEMA price_lab');
END;
GO

EXEC(N'CREATE SCHEMA price_lab');
GO

CREATE TABLE price_lab.items (
    item_id INT NOT NULL,
    name NVARCHAR(80) NOT NULL,
    price INT NOT NULL CHECK (price >= 0),
    update_date DATE NOT NULL,
    CONSTRAINT pk_items PRIMARY KEY (item_id, update_date)
);

CREATE TABLE price_lab.orders (
    order_id INT NOT NULL PRIMARY KEY,
    user_id INT NOT NULL,
    item_id INT NOT NULL,
    order_date DATE NOT NULL
);

-- FK на items(item_id) нет: item_id повторяется в истории цен и не уникален.
-- BIG: 120 товаров × 18 цен = 2160 строк; 120 000 покупок.
;WITH digits AS (
    SELECT v.d
    FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) v(d)
),
nums AS (
    SELECT
        1 + a.d + 10 * b.d + 100 * c.d + 1000 * d.d
        + 10000 * e.d + 100000 * f.d AS n
    FROM digits a
    CROSS JOIN digits b
    CROSS JOIN digits c
    CROSS JOIN digits d
    CROSS JOIN digits e
    CROSS JOIN digits f
)
INSERT INTO price_lab.items (item_id, name, price, update_date)
SELECT
    3001 + p.n,
    CONCAT(N'Товар ', 3001 + p.n),
    50 + ((p.n * 17 + m.n * 11) % 250),
    DATEADD(MONTH, m.n, CONVERT(date, '20241201', 112))
FROM (SELECT n - 1 AS n FROM nums WHERE n <= 120) p
CROSS JOIN (SELECT n - 1 AS n FROM nums WHERE n <= 18) m;

;WITH digits AS (
    SELECT v.d
    FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) v(d)
),
nums AS (
    SELECT
        1 + a.d + 10 * b.d + 100 * c.d + 1000 * d.d
        + 10000 * e.d + 100000 * f.d AS n
    FROM digits a
    CROSS JOIN digits b
    CROSS JOIN digits c
    CROSS JOIN digits d
    CROSS JOIN digits e
    CROSS JOIN digits f
)
INSERT INTO price_lab.orders (order_id, user_id, item_id, order_date)
SELECT
    n,
    CASE
        WHEN n % 10 < 4 THEN 1
        ELSE 2 + ((n * 31) % 2999)
    END,
    CASE
        WHEN n % 10 < 6 THEN 3001 + (n % 12)
        ELSE 3001 + ((n * 13 + (n / 97)) % 120)
    END,
    DATEADD(DAY, (n * 37) % 455, CONVERT(date, '20250101', 112))
FROM nums
WHERE n <= 120000;

UPDATE STATISTICS price_lab.items;
UPDATE STATISTICS price_lab.orders;

-- Встроенных дополнительных индексов нет, кроме PK. Эксперименты создают индексы вручную.
