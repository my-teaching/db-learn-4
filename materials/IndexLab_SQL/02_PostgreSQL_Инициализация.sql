/*
Демонстрационная база: IndexLab — PostgreSQL

Контрольные данные:
  Customers   = 30 000
  Products    = 10 000
  Orders      = 300 000
  OrderItems  = 900 000 (по три позиции на заказ)

  CustomerID = 47 -> ровно 120 000 заказов (40% таблицы)
  CustomerID = 48 -> ровно 9 заказов (редкое значение)

  Статусы заказов: Paid 85%, Pending 5%, Cancelled 6%, Shipped 4%.
  Даты заказов: 1 000 разных дат, по 300 заказов на каждую.

Зачем такое распределение:
  Клиент 48 помогает показать целевой поиск по индексу.
  Клиент 47 помогает показать, почему полный просмотр иногда выгоднее.
  По остальным полям мы будем создавать простые, составные и условные индексы.

Сначала выполняем весь файл целиком, затем проверяем контрольные запросы в конце.
При повторном запуске учебные объекты IndexLab создаются заново.
Не используйте эту команду пересоздания для базы с нужными вам данными.
*/

DROP SCHEMA IF EXISTS indexlab CASCADE;
CREATE SCHEMA indexlab;
SET search_path TO indexlab, public;

/*
Шаг 1. Создаём четыре связанные таблицы.
Первичные ключи нужны для целостности данных.
Индекс по CustomerID в Orders пока специально НЕ создаём.
*/
CREATE TABLE customers
(
    customer_id integer NOT NULL,
    full_name   text NOT NULL,
    city        text NOT NULL,
    CONSTRAINT pk_customers PRIMARY KEY (customer_id)
);

CREATE TABLE products
(
    product_id   integer NOT NULL,
    product_name text NOT NULL,
    category     text NOT NULL,
    price        numeric(12, 2) NOT NULL,
    CONSTRAINT pk_products PRIMARY KEY (product_id),
    CONSTRAINT ck_products_price CHECK (price >= 0)
);

CREATE TABLE orders
(
    order_id     bigint NOT NULL,
    customer_id  integer NOT NULL,
    order_date   date NOT NULL,
    status       varchar(20) NOT NULL,
    total_amount numeric(12, 2) NOT NULL,
    channel      varchar(20) NOT NULL,
    note         text NULL,
    CONSTRAINT pk_orders PRIMARY KEY (order_id),
    CONSTRAINT fk_orders_customers FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    CONSTRAINT ck_orders_amount CHECK (total_amount >= 0)
);

CREATE TABLE order_items
(
    order_item_id bigint NOT NULL,
    order_id      bigint NOT NULL,
    product_id    integer NOT NULL,
    quantity      smallint NOT NULL,
    unit_price    numeric(12, 2) NOT NULL,
    CONSTRAINT pk_order_items PRIMARY KEY (order_item_id),
    CONSTRAINT fk_order_items_orders FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT fk_order_items_products FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT ck_order_items_quantity CHECK (quantity > 0),
    CONSTRAINT ck_order_items_unit_price CHECK (unit_price >= 0)
);

/*
Шаг 2. Готовим последовательность чисел для воспроизводимой генерации.
Одни и те же номера дают одинаковое количество строк и одинаковые значения.
*/
DROP TABLE IF EXISTS demo_numbers;

CREATE TEMP TABLE demo_numbers AS
SELECT generate_series(1, 300000)::bigint AS n;

CREATE UNIQUE INDEX ix_demo_numbers_n ON demo_numbers(n);
ANALYZE demo_numbers;

/*
Шаг 3. Создаём клиентов и товары.
Идентификаторы заполняем явно, чтобы все проверки получались одинаковыми.
*/
INSERT INTO customers (customer_id, full_name, city)
SELECT n::integer,
       'Клиент ' || n::text,
       (ARRAY['Москва', 'Казань', 'Омск', 'Самара', 'Уфа'])[(n % 5 + 1)::integer]
FROM demo_numbers
WHERE n <= 30000;

INSERT INTO products (product_id, product_name, category, price)
SELECT n::integer,
       'Товар ' || n::text,
       (ARRAY['Ноутбуки', 'Мониторы', 'Периферия', 'Сетевое оборудование'])[(n % 4 + 1)::integer],
       ((10000 + (n * 17) % 500000)::numeric / 100)::numeric(12, 2)
FROM demo_numbers
WHERE n <= 10000;

/*
Шаг 4. Создаём заказы.
Первым 120 000 заказам назначаем клиента 47.
Девять заказов с номерами 299731–299739 назначаем клиенту 48.
Остальным заказам назначаем клиентов, кроме 47 и 48.
Таким образом мы не зависим от случайной генерации и не исправляем данные после вставки.
*/
INSERT INTO orders
    (order_id, customer_id, order_date, status, total_amount, channel, note)
SELECT n,
       CASE
           WHEN n <= 120000 THEN 47
           WHEN n BETWEEN 299731 AND 299739 THEN 48
           WHEN (n * 7919) % 29998 < 46 THEN ((n * 7919) % 29998 + 1)::integer
           ELSE ((n * 7919) % 29998 + 3)::integer
       END,
       DATE '2023-01-01' + (n % 1000)::integer,
       CASE
           WHEN mix.status_seed % 100 < 85 THEN 'Paid'
           WHEN mix.status_seed % 100 < 90 THEN 'Pending'
           WHEN mix.status_seed % 100 < 96 THEN 'Cancelled'
           ELSE 'Shipped'
       END,
       ((10000 + (n * 37) % 200000 * 10)::numeric / 100)::numeric(12, 2),
       (ARRAY['Web', 'Mobile', 'Store', 'Partner'])[((n / 1000) % 4 + 1)::integer],
       CASE WHEN n % 23 = 0 THEN 'Приоритетная доставка' ELSE NULL END
FROM demo_numbers
CROSS JOIN LATERAL (VALUES (
    CASE
        WHEN n % 1000 >= 731
            THEN 731 + ((n % 1000 - 731 + (n / 1000) * 37) % 269)
        ELSE (n % 1000 + (n / 1000) * 37) % 731
    END
)) AS mix(status_seed);

/*
Шаг 5. Создаём по три позиции на каждый заказ.
В демонстрации количество товара в позиции равно 1.
Цена трёх позиций в сумме точно равна TotalAmount соответствующего заказа.
*/
INSERT INTO order_items
    (order_item_id, order_id, product_id, quantity, unit_price)
SELECT (o.order_id - 1) * 3 + pos.item_no,
       o.order_id,
       ((o.order_id * 17 + pos.item_no * 101) % 10000 + 1)::integer,
       1::smallint,
       ((CASE WHEN pos.item_no < 3 THEN a.total_cents / 3
              ELSE a.total_cents - 2 * (a.total_cents / 3) END)::numeric / 100)::numeric(12, 2)
FROM orders AS o
CROSS JOIN (VALUES (1), (2), (3)) AS pos(item_no)
CROSS JOIN LATERAL (SELECT (o.total_amount * 100)::bigint AS total_cents) AS a;

/*
Шаг 6. Обновляем статистику таблиц.
Она нужна СУБД, чтобы оценивать, сколько строк вернут запросы.
*/
ANALYZE customers;
ANALYZE products;
ANALYZE orders;
ANALYZE order_items;

/*
Контрольные запросы. Сначала проверяем цифры, только затем проводим демонстрацию.
Ожидаем 30 000 / 10 000 / 300 000 / 900 000 строк;
для клиентов 47 и 48 — соответственно 120 000 и 9 заказов;
для Paid / Pending / Cancelled / Shipped — 255 000 / 15 000 / 18 000 / 12 000;
по датам — 1 000 различных дат, по 300 заказов;
сумма позиций каждого заказа должна совпадать с TotalAmount.
*/
SELECT 'Customers' AS table_name, COUNT(*) AS rows_count FROM customers
UNION ALL SELECT 'Products', COUNT(*) FROM products
UNION ALL SELECT 'Orders', COUNT(*) FROM orders
UNION ALL SELECT 'OrderItems', COUNT(*) FROM order_items;

SELECT customer_id, COUNT(*) AS orders_count
FROM orders
WHERE customer_id IN (47, 48)
GROUP BY customer_id
ORDER BY customer_id;

SELECT status, COUNT(*) AS orders_count
FROM orders
GROUP BY status
ORDER BY status;

SELECT COUNT(*) AS different_dates,
       MIN(daily_count) AS minimum_per_date,
       MAX(daily_count) AS maximum_per_date
FROM (SELECT order_date, COUNT(*) AS daily_count
      FROM orders GROUP BY order_date) AS x;

SELECT COUNT(*) AS rare_amount_count
FROM orders
WHERE total_amount = 4665.80;

SELECT COUNT(*) AS pending_frequent_client_from_2025
FROM orders
WHERE status = 'Pending' AND customer_id = 47 AND order_date >= DATE '2025-01-01';

SELECT COUNT(*) AS orders_with_wrong_total
FROM orders AS o
JOIN (SELECT order_id, SUM(quantity::numeric * unit_price) AS sum_items
      FROM order_items GROUP BY order_id) AS i ON i.order_id = o.order_id
WHERE i.sum_items <> o.total_amount;

DROP TABLE demo_numbers;
