-- PriceLab: учебный демонстрационный стенд
-- Данные ниже полностью синтетические, предназначены для повторяемого обучения.
-- ВНИМАНИЕ: запуск инициализации удаляет и пересоздаёт ТОЛЬКО схему price_lab.

IF SCHEMA_ID(N'price_lab') IS NOT NULL
BEGIN
    IF OBJECT_ID(N'price_lab.orders', N'U') IS NOT NULL
        DROP TABLE price_lab.orders;

    IF OBJECT_ID(N'price_lab.items', N'U') IS NOT NULL
        DROP TABLE price_lab.items;

    EXECUTE (N'DROP SCHEMA price_lab');
END
GO

EXECUTE (N'CREATE SCHEMA price_lab');
GO

CREATE TABLE price_lab.items (
    item_id INT NOT NULL,
    name NVARCHAR (80) NOT NULL,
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
INSERT INTO price_lab.items (
    item_id,
    name,
    price,
    update_date
)
VALUES
    (3001, N'Наушники', 120, '2025-12-01'),
    (3001, N'Наушники', 90, '2026-01-10'),
    (3001, N'Наушники', 110, '2026-01-20'),
    (3001, N'Наушники', 115, '2026-02-01'),
    (3002, N'Колонка', 45, '2025-11-01'),
    (3002, N'Колонка', 50, '2026-01-01'),
    (3002, N'Колонка', 60, '2026-02-02'),
    (3003, N'Плеер', 200, '2025-12-15'),
    (3003, N'Плеер', 180, '2026-01-25'),
    (3004, N'Кабель', 75, '2026-02-02'),
    (3005, N'Чехол', 20, '2025-01-01'),
    (3005, N'Чехол', 22, '2026-01-15');

INSERT INTO price_lab.orders (
    order_id,
    user_id,
    item_id,
    order_date
)
VALUES
    (101, 1, 3001, '2025-12-12'),
    (102, 2, 3001, '2026-01-15'),
    (103, 3, 3001, '2026-01-25'),
    (104, 1, 3002, '2025-12-22'),
    (105, 2, 3002, '2026-01-17'),
    (106, 3, 3003, '2025-12-20'),
    (107, 4, 3003, '2026-01-31'),
    (108, 5, 3005, '2026-01-16'),
    (109, 6, 3001, '2026-02-01'),
    (110, 7, 3002, '2026-02-02'),
    (111, 8, 3004, '2026-01-10'),
    (112, 9, 3005, '2025-07-11');

UPDATE STATISTICS price_lab.items;
UPDATE STATISTICS price_lab.orders;

-- 12 строк в каждой таблице; 10 покупок с действовавшей ценой до 02.02.2026; сумма 952.
