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
INSERT INTO items (
    item_id,
    name,
    price,
    update_date
)
VALUES
    (3001, 'Наушники', 120, DATE '2025-12-01'),
    (3001, 'Наушники', 90, DATE '2026-01-10'),
    (3001, 'Наушники', 110, DATE '2026-01-20'),
    (3001, 'Наушники', 115, DATE '2026-02-01'),
    (3002, 'Колонка', 45, DATE '2025-11-01'),
    (3002, 'Колонка', 50, DATE '2026-01-01'),
    (3002, 'Колонка', 60, DATE '2026-02-02'),
    (3003, 'Плеер', 200, DATE '2025-12-15'),
    (3003, 'Плеер', 180, DATE '2026-01-25'),
    (3004, 'Кабель', 75, DATE '2026-02-02'),
    (3005, 'Чехол', 20, DATE '2025-01-01'),
    (3005, 'Чехол', 22, DATE '2026-01-15');

INSERT INTO orders (
    order_id,
    user_id,
    item_id,
    order_date
)
VALUES
    (101, 1, 3001, DATE '2025-12-12'),
    (102, 2, 3001, DATE '2026-01-15'),
    (103, 3, 3001, DATE '2026-01-25'),
    (104, 1, 3002, DATE '2025-12-22'),
    (105, 2, 3002, DATE '2026-01-17'),
    (106, 3, 3003, DATE '2025-12-20'),
    (107, 4, 3003, DATE '2026-01-31'),
    (108, 5, 3005, DATE '2026-01-16'),
    (109, 6, 3001, DATE '2026-02-01'),
    (110, 7, 3002, DATE '2026-02-02'),
    (111, 8, 3004, DATE '2026-01-10'),
    (112, 9, 3005, DATE '2025-07-11');

ANALYZE items;
ANALYZE orders;

-- 12 строк в каждой таблице; 10 покупок с действовавшей ценой до 02.02.2026; сумма 952.
