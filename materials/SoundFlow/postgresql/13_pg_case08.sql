-- SOUND FLOW / КЕЙС 08. Комплексный отчёт: исправление плана без изменения результата
-- СУБД: PostgreSQL 17+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_pg_reset_indexes.sql до эксперимента.


-- ЦЕЛЬ: топ-5 исполнителей за март 2025 по прослушиваниям.
-- Дополнительно: уникальные слушатели и число треков, которые лайкали.
-- Число лайкнутых треков -- среди треков, прослушанных в марте;
-- сами лайки могли быть поставлены в любой день.

-- A. Корректно, но потенциально дорого: соединяем два факта,
-- затем DISTINCT компенсирует размножение событий после JOIN Likes.
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.artist_id,
       a.artist_name,
       COUNT(DISTINCT h.listen_id) AS listen_count,
       COUNT(DISTINCT h.user_id) AS unique_listeners,
       COUNT(DISTINCT l.track_id) AS liked_tracks
FROM soundflow.artists AS a
JOIN soundflow.albums AS al
  ON al.artist_id = a.artist_id
JOIN soundflow.tracks AS t
  ON t.album_id = al.album_id
JOIN soundflow.listening_history AS h
  ON h.track_id = t.track_id
LEFT JOIN soundflow.likes AS l
  ON l.track_id = t.track_id
WHERE h.played_at >= TIMESTAMP '2025-03-01'
  AND h.played_at <  TIMESTAMP '2025-04-01'
GROUP BY a.artist_id, a.artist_name
ORDER BY listen_count DESC, a.artist_id
LIMIT 5;

-- B. Предагрегация фактов отдельно, соединяем уже компактные группы.
-- Важно: сначала проверяем одинаковые пять строк/числа, затем планы.
EXPLAIN (ANALYZE, BUFFERS)
WITH per_artist_plays AS (
    SELECT al.artist_id,
           COUNT(*) AS listen_count,
           COUNT(DISTINCT h.user_id) AS unique_listeners
    FROM soundflow.listening_history AS h
    JOIN soundflow.tracks AS t
      ON t.track_id = h.track_id
    JOIN soundflow.albums AS al
      ON al.album_id = t.album_id
    WHERE h.played_at >= TIMESTAMP '2025-03-01'
      AND h.played_at <  TIMESTAMP '2025-04-01'
    GROUP BY al.artist_id
), march_tracks AS (
    SELECT DISTINCT h.track_id
    FROM soundflow.listening_history AS h
    WHERE h.played_at >= TIMESTAMP '2025-03-01'
      AND h.played_at <  TIMESTAMP '2025-04-01'
), per_artist_likes AS (
    SELECT al.artist_id,
           COUNT(DISTINCT l.track_id) AS liked_tracks
    FROM march_tracks AS mt
    JOIN soundflow.likes AS l
      ON l.track_id = mt.track_id
    JOIN soundflow.tracks AS t
      ON t.track_id = mt.track_id
    JOIN soundflow.albums AS al
      ON al.album_id = t.album_id
    GROUP BY al.artist_id
)
SELECT a.artist_id, a.artist_name,
       p.listen_count, p.unique_listeners,
       COALESCE(l.liked_tracks, 0) AS liked_tracks
FROM per_artist_plays AS p
JOIN soundflow.artists AS a
  ON a.artist_id = p.artist_id
LEFT JOIN per_artist_likes AS l
  ON l.artist_id = p.artist_id
ORDER BY p.listen_count DESC, a.artist_id
LIMIT 5;

-- ПЛАН ЭКСПЕРИМЕНТА: reset_indexes → A/B → создать индекс из кейса 5
-- → A/B повторно. Оценить чтения и объём строк перед агрегатами.
