-- SOUND FLOW / КЕЙС 05. Возвращаемся к SARGability: месяц прослушивания
-- СУБД: PostgreSQL 17+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_pg_reset_indexes.sql до эксперимента.


-- ШАГ 1. Два запроса эквивалентны по результату на нашей таблице TIMESTAMP.
-- Первая запись вычисляет функцию от колонки.
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) AS march_listens
FROM soundflow.listening_history AS h
WHERE EXTRACT(YEAR FROM h.played_at) = 2025
  AND EXTRACT(MONTH FROM h.played_at) = 3;

-- ШАГ 2. Диапазон по исходному значению колонки.
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) AS march_listens
FROM soundflow.listening_history AS h
WHERE h.played_at >= TIMESTAMP '2025-03-01'
  AND h.played_at <  TIMESTAMP '2025-04-01';

-- ШАГ 3. Индекс создаётся ТОЛЬКО после сравнения без него.
CREATE INDEX IF NOT EXISTS ix_sf_history_played
    ON soundflow.listening_history (played_at);
ANALYZE soundflow.listening_history;

-- ШАГ 4. Повторите шаги 1 и 2. Сравните Index Cond и Filter,
-- Buffers и фактические строки (не ожидайте обязательного Index Scan).
