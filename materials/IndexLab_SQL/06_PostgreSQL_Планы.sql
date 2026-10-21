/*
IndexLab — планы выполнения и проверка индексов. Занятие 2.

Используем те же четыре таблицы и те же распределения, что на занятии по индексам.
Перед запуском заново выполните файл инициализации своей СУБД.
Это важно: тогда старые учебные индексы не повлияют на сравнение.

В каждом кейсе читаем план и отвечаем на три вопроса:
  Как СУБД получила строки? Сколько строк ожидала? Что сделала дальше?
В реальном оптимизаторе точное название оператора не гарантируется.
Мы сравниваем причины и фактический план, а не стараемся угадать одну иконку.
*/

SET search_path TO indexlab, public;

/*
Подготовка второй практики.

Начинаем без дополнительных индексов, чтобы каждый опыт был воспроизводимым.
Первичные ключи и внешние ключи остаются на месте.
*/
DROP INDEX IF EXISTS ix_orders_customerid;
DROP INDEX IF EXISTS ix_orders_orderdate;
DROP INDEX IF EXISTS ix_orders_totalamount;
DROP INDEX IF EXISTS ix_orders_customer_cover;
DROP INDEX IF EXISTS ix_orders_datecustomer;
DROP INDEX IF EXISTS ix_orders_customerdate;
DROP INDEX IF EXISTS ix_orders_customerdate_cover;
DROP INDEX IF EXISTS ix_orders_pending_customerdate;
DROP INDEX IF EXISTS ix_orders_status;
DROP INDEX IF EXISTS ix_orders_channel;
DROP INDEX IF EXISTS ix_orders_amount_write;
DROP INDEX IF EXISTS ix_orders_status_write;
DROP INDEX IF EXISTS ix_orders_channel_write;
DROP INDEX IF EXISTS ix_orders_customer_group;
DROP INDEX IF EXISTS ix_orders_date_order_cover;
DROP INDEX IF EXISTS ix_orders_orderdate_sarg;

/*
Практика 2. Кейс 1. Редкий и частый клиент — два разных плана.

Один и тот же индекс. Первый запрос возвращает 9 строк, второй — 120 000.
Сравниваем способ доступа, оценку строк и фактическое количество.
Объясняем, почему выгодность индекса зависит от доли результата.
*/
CREATE INDEX ix_orders_customerid ON orders(customer_id);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 47;

/*
Практика 2. Кейс 2. Дополнительное чтение строк и INCLUDE.

Сначала узкий индекс только по CustomerID, затем покрывающий индекс.
План помогает увидеть, нужны ли дополнительные обращения к основным строкам.
На SQL Server ищем Key Lookup, на PostgreSQL смотрим доступ к heap или Index Only Scan.
В SQL Server OrderID уже служит адресом строки в индексе;
в PostgreSQL его отдельно включаем для полного покрытия.
INCLUDE не меняет порядок поиска в дереве.
*/
EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48;

DROP INDEX ix_orders_customerid;
CREATE INDEX ix_orders_customer_cover
ON orders(customer_id) INCLUDE (order_id, order_date, status, total_amount);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48;

/*
Практика 2. Кейс 3. Неподходящий и подходящий порядок составного индекса.

Сравниваем два индекса для одного и того же запроса.
Сначала сортировка ключей по дате, затем по клиенту; потом наоборот.
Нас интересует, как меняется доступный диапазон поиска.
*/
DROP INDEX ix_orders_customer_cover;
CREATE INDEX ix_orders_datecustomer ON orders(order_date, customer_id);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48 AND order_date >= DATE '2025-01-01';

DROP INDEX ix_orders_datecustomer;
CREATE INDEX ix_orders_customerdate ON orders(customer_id, order_date);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48 AND order_date >= DATE '2025-01-01';

/*
Практика 2. Кейс 4. Индекс может помочь ORDER BY.

Запрашиваем первые 100 заказов по дате и номеру заказа.
До подходящего индекса плану может понадобиться явная сортировка.
После создания индекса нужный порядок может поступать прямо из дерева.
Учитываем не только Sort, но и чтение строк для вывода.
*/
DROP INDEX ix_orders_customerdate;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, order_date, customer_id, status, total_amount
FROM orders
ORDER BY order_date, order_id
LIMIT 100;

CREATE INDEX ix_orders_date_order_cover
ON orders(order_date, order_id)
INCLUDE (customer_id, status, total_amount);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, order_date, customer_id, status, total_amount
FROM orders
ORDER BY order_date, order_id
LIMIT 100;

/*
Практика 2. Кейс 5. Индекс может помочь GROUP BY.

Группируем заказы клиентов от 100 до 1 000.
Индекс по CustomerID может дать строки в порядке группировки.
Сравниваем способ агрегирования и наличие сортировки.
Индекс не обязан ускорять каждую группировку.
*/
DROP INDEX ix_orders_date_order_cover;

EXPLAIN (ANALYZE, BUFFERS)
SELECT customer_id, COUNT(*) AS orders_count
FROM orders
WHERE customer_id BETWEEN 100 AND 1000
GROUP BY customer_id
ORDER BY customer_id;

CREATE INDEX ix_orders_customer_group ON orders(customer_id);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT customer_id, COUNT(*) AS orders_count
FROM orders
WHERE customer_id BETWEEN 100 AND 1000
GROUP BY customer_id
ORDER BY customer_id;

/*
Практика 2. Кейс 6. Дополнительные индексы нужно обслуживать при записи.

Дважды вставляем один и тот же учебный заказ в транзакции и сразу откатываем.
Сначала дополнительных индексов нет, затем добавляем несколько.
Сравниваем операции записи и затраты на обслуживание структур.
Миллисекунды двух запусков сами по себе не являются строгим измерением.
*/
DROP INDEX ix_orders_customer_group;

BEGIN;
EXPLAIN (ANALYZE, BUFFERS)
INSERT INTO orders
    (order_id, customer_id, order_date, status, total_amount, channel, note)
VALUES (900001, 48, DATE '2025-02-01', 'Pending', 999.99, 'Web', 'Демонстрация');
ROLLBACK;

CREATE INDEX ix_orders_status_write ON orders(status);
CREATE INDEX ix_orders_channel_write ON orders(channel);
CREATE INDEX ix_orders_amount_write ON orders(total_amount);

BEGIN;
EXPLAIN (ANALYZE, BUFFERS)
INSERT INTO orders
    (order_id, customer_id, order_date, status, total_amount, channel, note)
VALUES (900001, 48, DATE '2025-02-01', 'Pending', 999.99, 'Web', 'Демонстрация');
ROLLBACK;

/*
Практика 2. Кейс 7. Условие поиска и SARGability.

SARGability — возможность использовать условие для целевого поиска по ключу индекса.
Сравниваем два способа выбрать заказы за январь 2025 года.
Сначала применяем функции к колонке даты: YEAR() и MONTH() либо их аналог.
Затем задаём диапазон: с 1 января включительно до 1 февраля исключительно.
Ищем в плане отличие чтения индекса подряд от поиска по диапазону.
*/
DROP INDEX ix_orders_status_write;
DROP INDEX ix_orders_channel_write;
DROP INDEX ix_orders_amount_write;
CREATE INDEX ix_orders_orderdate_sarg ON orders(order_date);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) AS january_orders
FROM orders
WHERE EXTRACT(YEAR FROM order_date) = 2025
  AND EXTRACT(MONTH FROM order_date) = 1;

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) AS january_orders
FROM orders
WHERE order_date >= DATE '2025-01-01' AND order_date < DATE '2025-02-01';

/*
Итог занятия.

Если план использует Scan, это ещё не ошибка.
Сначала выясняем долю строк, состав индекса, нужные колонки и оценку количества.
Затем решаем, действительно ли стоит создавать или менять индекс.
*/
SELECT COUNT(*) AS january_orders
FROM orders
WHERE order_date >= DATE '2025-01-01' AND order_date < DATE '2025-02-01';
