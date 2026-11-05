-- SOUND FLOW / КЕЙС 07. Последнее прослушивание: ROW_NUMBER, DISTINCT ON, LATERAL, scalar
-- СУБД: PostgreSQL 17+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_pg_reset_indexes.sql до эксперимента.


-- Для честного сравнения берём ОДНИХ И ТЕХ ЖЕ пользователей 1..250.
-- При одинаковой дате tie-breaker: больший listen_id.

-- A. ROW_NUMBER: нумеруем события пользователей, оставляем первую запись.
EXPLAIN (ANALYZE, BUFFERS)
WITH ranked AS (
    SELECT h.user_id, h.track_id, h.played_at, h.listen_id,
           ROW_NUMBER() OVER (
               PARTITION BY h.user_id
               ORDER BY h.played_at DESC, h.listen_id DESC
           ) AS rn
    FROM soundflow.listening_history AS h
    WHERE h.user_id BETWEEN 1 AND 250
)
SELECT u.user_id, r.track_id, r.played_at
FROM soundflow.users AS u
LEFT JOIN ranked AS r
  ON r.user_id = u.user_id AND r.rn = 1
WHERE u.user_id BETWEEN 1 AND 250
ORDER BY u.user_id;

-- B. DISTINCT ON: специфическая для PostgreSQL операция первой записи группы.
EXPLAIN (ANALYZE, BUFFERS)
SELECT DISTINCT ON (u.user_id)
       u.user_id, h.track_id, h.played_at
FROM soundflow.users AS u
LEFT JOIN soundflow.listening_history AS h
  ON h.user_id = u.user_id
WHERE u.user_id BETWEEN 1 AND 250
ORDER BY u.user_id, h.played_at DESC NULLS LAST,
         h.listen_id DESC NULLS LAST;

-- C. LATERAL: для пользователя найти одну последнюю запись.
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.user_id, recent.track_id, recent.played_at
FROM soundflow.users AS u
LEFT JOIN LATERAL (
    SELECT h.track_id, h.played_at
    FROM soundflow.listening_history AS h
    WHERE h.user_id = u.user_id
    ORDER BY h.played_at DESC, h.listen_id DESC
    LIMIT 1
) AS recent ON TRUE
WHERE u.user_id BETWEEN 1 AND 250
ORDER BY u.user_id;

-- D. Скалярный коррелированный подзапрос: одно значение на выражение.
-- Для второго значения повторяем текст поиска (оптимизатор может делить работу).
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.user_id,
       (
           SELECT h.track_id
           FROM soundflow.listening_history AS h
           WHERE h.user_id = u.user_id
           ORDER BY h.played_at DESC, h.listen_id DESC
           LIMIT 1
       ) AS track_id,
       (
           SELECT h.played_at
           FROM soundflow.listening_history AS h
           WHERE h.user_id = u.user_id
           ORDER BY h.played_at DESC, h.listen_id DESC
           LIMIT 1
       ) AS played_at
FROM soundflow.users AS u
WHERE u.user_id BETWEEN 1 AND 250
ORDER BY u.user_id;

-- Создаём индекс ПОСЛЕ базовых планов, повторяем A/B/C/D.
CREATE INDEX IF NOT EXISTS ix_sf_history_user_latest
    ON soundflow.listening_history
        (user_id, played_at DESC, listen_id DESC)
    INCLUDE (track_id);
ANALYZE soundflow.listening_history;
-- Смотрите loops у Index Scan под Nested Loop, BUFFERS, Sort, WindowAgg.
