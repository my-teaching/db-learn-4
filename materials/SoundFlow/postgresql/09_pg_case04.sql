-- SOUND FLOW / КЕЙС 04. Алгоритмы соединения: Nested Loop, Hash Join, Merge Join
-- СУБД: PostgreSQL 17+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_pg_reset_indexes.sql до эксперимента.


-- ШАГ 1. Соединение узкой выборки по исполнителю и интервалу дат.
-- Операторы выбирает оптимизатор; не используем принудительные подсказки.
EXPLAIN (ANALYZE, BUFFERS)
SELECT h.user_id,
       h.played_at,
       t.track_title,
       a.artist_name
FROM soundflow.listening_history AS h
JOIN soundflow.tracks AS t
  ON t.track_id = h.track_id
JOIN soundflow.albums AS al
  ON al.album_id = t.album_id
JOIN soundflow.artists AS a
  ON a.artist_id = al.artist_id
WHERE a.artist_id = 7
  AND h.played_at >= TIMESTAMP '2025-03-01'
  AND h.played_at <  TIMESTAMP '2025-04-01';

-- ШАГ 2. Проверка варианта индекса для первого соединения.
CREATE INDEX IF NOT EXISTS ix_sf_history_track_date
    ON soundflow.listening_history (track_id, played_at)
    INCLUDE (user_id);
ANALYZE soundflow.listening_history;

-- ШАГ 3. Повторите ШАГ 1, объясните изменившиеся пути доступа.
-- Nested Loop = повторные поиски; Hash Join = хеш-таблица одной стороны;
-- Merge Join = сопоставление уже упорядоченных потоков.
