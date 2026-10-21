/*
IndexLab — практическая демонстрация индексов. Занятие 1.

Выполняем кейсы по порядку, небольшими блоками.
У каждого кейса одна схема: вопрос -> создаём индекс -> выполняем запрос -> читаем план.
Наша цель — понять, почему выбран именно этот путь, а не добиваться любого оператора силой.

Перед началом должна быть выполнена инициализация IndexLab.
Этот файл можно запускать повторно: вначале убираются созданные ранее учебные индексы.
*/

SET search_path TO indexlab, public;

/*
Подготовка практики.

Удаляем только дополнительные учебные индексы; первичные ключи не трогаем.
Это позволяет начать с одного и того же исходного состояния.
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
Практика 1. Кейс 0. Поиск без дополнительного индекса.

Ищем девять заказов клиента 48. Индекса по CustomerID ещё нет.
Смотрим, как СУБД читает таблицу, несмотря на малый результат.
Первичный ключ OrderID НЕ помогает напрямую отбирать по CustomerID.
*/
EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48;

/*
Практика 1. Кейс 1. Индекс создан, но результат слишком большой.

Создаём простой индекс по CustomerID и запрашиваем клиента 47.
Он встречается в 120 000 из 300 000 строк (40%).
Сравниваем два возможных пути: использовать индекс и затем обращаться за другими
колонками либо один раз прочитать основную таблицу.
Индекс существует, но полный просмотр может оказаться дешевле.
*/
CREATE INDEX ix_orders_customerid ON orders(customer_id);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 47;

/*
Практика 1. Кейс 2. Тот же индекс для редкого клиента.

Снова ищем клиента 48: теперь подходящих строк всего девять.
Ожидаем, что точечный поиск по индексу окажется выгоднее полного просмотра.
Для дополнительных колонок ещё может потребоваться чтение основной строки.
*/
EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48;

/*
Практика 1. Кейс 3. Простой индекс по дате.

Проверим поиск заказов за 1 января 2025 года.
На каждую дату приходится ровно 300 заказов из 300 000.
Это второй независимый пример обычного индекса — уже не по CustomerID.
*/
CREATE INDEX ix_orders_orderdate ON orders(order_date);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status
FROM orders
WHERE order_date = DATE '2025-01-01';

/*
Практика 1. Кейс 4. Простой индекс по сумме.

Проверим значение 4665.80: во всей таблице оно встречается ровно два раза.
Здесь индекс ищет уже не клиента и не дату, а конкретную сумму заказа.
*/
CREATE INDEX ix_orders_totalamount ON orders(total_amount);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, total_amount
FROM orders
WHERE total_amount = 4665.80;

/*
Практика 1. Кейс 5. INCLUDE: данные для ответа внутри индекса.

Узкий индекс помогает найти строки, но не хранит все запрошенные колонки.
Сначала смотрим дополнительное чтение основной таблицы.
Затем создаём покрывающий индекс: значения в INCLUDE помогают вернуть результат,
не меняя порядок ключей дерева.
В SQL Server OrderID входит в дополнительный индекс как адрес строки.
В PostgreSQL order_id для полного покрытия добавляем в INCLUDE явно;
проверка видимости всё ещё может потребовать доступ к основной таблице.
*/
EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48;

DROP INDEX ix_orders_customerid;
CREATE INDEX ix_orders_customer_cover
ON orders(customer_id)
INCLUDE (order_id, order_date, status, total_amount);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id, customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48;

/*
Практика 1. Кейс 6. Составной индекс и порядок колонок.

Ищем клиента 48 и заказы начиная с 1 января 2025 года.
Сравниваем (OrderDate, CustomerID) и (CustomerID, OrderDate).
При равенстве по клиенту и диапазоне дат второй порядок естественнее:
сначала находим клиента, потом ограничиваем его даты.
Проверяем не только имя оператора, но и условие поиска в плане.
*/
DROP INDEX ix_orders_customer_cover;
DROP INDEX ix_orders_orderdate;
DROP INDEX ix_orders_totalamount;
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
Практика 1. Кейс 7. Составной индекс вместе с INCLUDE.

Теперь используем два ключа поиска и добавляем колонки для вывода.
Проверяем, сократились ли дополнительные обращения к основной таблице.
Поиск задают ключи; INCLUDE хранит полезные для ответа значения.
*/
DROP INDEX ix_orders_customerdate;
CREATE INDEX ix_orders_customerdate_cover
ON orders(customer_id, order_date)
INCLUDE (status, total_amount);
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT customer_id, order_date, status, total_amount
FROM orders
WHERE customer_id = 48 AND order_date >= DATE '2025-01-01';

/*
Практика 1. Кейс 8. Фильтрованный (частичный) индекс.

Нужны только заказы со статусом Pending конкретного клиента начиная с 2025 года.
Создаём индекс, куда попадают только строки Pending; другие статусы не входят.
Для данного условия ожидаем ровно 1 800 подходящих строк.
Такой индекс полезен не для всех запросов, а для подходящего подмножества.
*/
DROP INDEX ix_orders_customerdate_cover;
CREATE INDEX ix_orders_pending_customerdate
ON orders(customer_id, order_date)
INCLUDE (total_amount)
WHERE status = 'Pending';
ANALYZE orders;

EXPLAIN (ANALYZE, BUFFERS)
SELECT customer_id, order_date, total_amount
FROM orders
WHERE status = 'Pending' AND customer_id = 47 AND order_date >= DATE '2025-01-01';

/*
Финальный контроль.

Смотрим, какие индексы созданы на Orders после всех кейсов.
Наличие индекса само по себе не гарантирует его выбор оптимизатором.
*/
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'indexlab' AND tablename = 'orders'
ORDER BY indexname;
