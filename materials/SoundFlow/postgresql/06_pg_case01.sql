-- SOUND FLOW / КЕЙС 01. Уникальные слушатели: JOIN + DISTINCT против EXISTS
-- СУБД: PostgreSQL 17+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_pg_reset_indexes.sql до эксперимента.


-- ШАГ 1. JOIN размножает строки: один слушатель мог включать треки артиста много раз.
-- Сравниваем количество совпадений с количеством УНИКАЛЬНЫХ пользователей.
SELECT COUNT(*) AS join_rows,
       COUNT(DISTINCT h.user_id) AS unique_listeners
FROM soundflow.listening_history AS h
JOIN soundflow.tracks AS t
  ON t.track_id = h.track_id
JOIN soundflow.albums AS a
  ON a.album_id = t.album_id
WHERE a.artist_id = 7;

-- ШАГ 2. Вариант A. Выдать пользователей после устранения повторений.
EXPLAIN (ANALYZE, BUFFERS)
SELECT DISTINCT h.user_id
FROM soundflow.listening_history AS h
JOIN soundflow.tracks AS t
  ON t.track_id = h.track_id
JOIN soundflow.albums AS a
  ON a.album_id = t.album_id
WHERE a.artist_id = 7;

-- ШАГ 3. Вариант B. Нам достаточно хотя бы одного совпадения (Semi Join).
-- EXISTS логически проверяет факт наличия; он не выдаёт историю прослушиваний.
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.user_id
FROM soundflow.users AS u
WHERE EXISTS (
    SELECT 1
    FROM soundflow.listening_history AS h
    JOIN soundflow.tracks AS t
      ON t.track_id = h.track_id
    JOIN soundflow.albums AS a
      ON a.album_id = t.album_id
    WHERE h.user_id = u.user_id
      AND a.artist_id = 7
);

-- ШАГ 4. Гипотеза об индексе: ускорим доступ к событиям по track_id.
-- Ключ не гарантирует Index Scan/Seek: решение за оптимизатором.
CREATE INDEX IF NOT EXISTS ix_sf_history_track_user
    ON soundflow.listening_history (track_id, user_id);
ANALYZE soundflow.listening_history;
-- Повторите планы из шагов 2 и 3, сравните BUFFERS/loops.
