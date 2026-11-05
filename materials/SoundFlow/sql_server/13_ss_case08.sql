-- SOUND FLOW / КЕЙС 08. Комплексный отчёт: исправление плана без изменения результата
-- СУБД: SQL Server 2019+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_ss_reset_indexes.sql до эксперимента.

USE SoundFlow;
GO


SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- ЦЕЛЬ: топ-5 исполнителей марта 2025.
-- Лайкнутые треки считаем только среди игравших в марте;
-- дата добавления лайка при этом не ограничена.
-- A. Корректно, но размножение событий в JOIN компенсируем DISTINCT.
SELECT TOP (5)
       a.artist_id,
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
WHERE h.played_at >= '20250301'
  AND h.played_at <  '20250401'
GROUP BY a.artist_id, a.artist_name
ORDER BY listen_count DESC, a.artist_id;

-- B. Раздельно считаем прослушивания и лайкнутые треки, затем JOIN.
;WITH per_artist_plays AS (
    SELECT al.artist_id,
           COUNT_BIG(*) AS listen_count,
           COUNT(DISTINCT h.user_id) AS unique_listeners
    FROM soundflow.listening_history AS h
    JOIN soundflow.tracks AS t
      ON t.track_id = h.track_id
    JOIN soundflow.albums AS al
      ON al.album_id = t.album_id
    WHERE h.played_at >= '20250301'
      AND h.played_at <  '20250401'
    GROUP BY al.artist_id
), march_tracks AS (
    SELECT DISTINCT h.track_id
    FROM soundflow.listening_history AS h
    WHERE h.played_at >= '20250301'
      AND h.played_at <  '20250401'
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
SELECT TOP (5)
       a.artist_id, a.artist_name,
       p.listen_count, p.unique_listeners,
       COALESCE(l.liked_tracks, 0) AS liked_tracks
FROM per_artist_plays AS p
JOIN soundflow.artists AS a
  ON a.artist_id = p.artist_id
LEFT JOIN per_artist_likes AS l
  ON l.artist_id = p.artist_id
ORDER BY p.listen_count DESC, a.artist_id;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
