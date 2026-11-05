-- PriceLab: учебный демонстрационный стенд
-- Данные ниже полностью синтетические, предназначены для повторяемого обучения.
-- ВНИМАНИЕ: запуск инициализации удаляет и пересоздаёт ТОЛЬКО схему price_lab.

DROP SCHEMA IF EXISTS price_lab CASCADE;
CREATE SCHEMA price_lab;

SET search_path TO price_lab, public;

CREATE TABLE items (
    item_id INTEGER NOT NULL,
    name VARCHAR(80) NOT NULL,
    price INTEGER NOT NULL CHECK (price >= 0),
    update_date DATE NOT NULL,
    CONSTRAINT pk_items PRIMARY KEY (item_id, update_date)
);

CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL,
    item_id INTEGER NOT NULL,
    order_date DATE NOT NULL
);

-- FK на items(item_id) нет: item_id повторяется в истории цен и не уникален.
-- BIG: 120 товаров × 18 цен = 2160 строк; 120 000 покупок.
INSERT INTO items (
    item_id,
    name,
    price,
    update_date
)
SELECT
    3001 + p,
    'Товар ' || (3001 + p)::text,
    50 + ((p * 17 + m * 11) % 250),
    (DATE '2024-12-01' + m * INTERVAL '1 month')::date
FROM generate_series(0, 119) AS p
CROSS JOIN generate_series(0, 17) AS m;

INSERT INTO orders (
    order_id,
    user_id,
    item_id,
    order_date
)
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
    DATE '2025-01-01' + ((n * 37) % 455)
FROM generate_series(1, 120000) AS n;

ANALYZE items;
ANALYZE orders;

-- Встроенных дополнительных индексов нет, кроме PK
