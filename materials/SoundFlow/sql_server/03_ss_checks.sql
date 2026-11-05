-- SoundFlow / контроль перед демонстрациями / SQL Server 2019+
-- Скрипт НЕ меняет данные. Включите нужную базу.
USE SoundFlow;
GO
SELECT 'users' AS entity, COUNT_BIG(*) AS rows FROM soundflow.users
UNION ALL SELECT 'artists', COUNT_BIG(*) FROM soundflow.artists
UNION ALL SELECT 'albums', COUNT_BIG(*) FROM soundflow.albums
UNION ALL SELECT 'tracks', COUNT_BIG(*) FROM soundflow.tracks
UNION ALL SELECT 'listening_history', COUNT_BIG(*) FROM soundflow.listening_history
UNION ALL SELECT 'likes', COUNT_BIG(*) FROM soundflow.likes
UNION ALL SELECT 'playlists', COUNT_BIG(*) FROM soundflow.playlists
UNION ALL SELECT 'playlist_tracks', COUNT_BIG(*) FROM soundflow.playlist_tracks;

SELECT COUNT_BIG(*) AS march_listens
FROM soundflow.listening_history AS h
WHERE h.played_at >= '20250301'
  AND h.played_at <  '20250401';

SELECT COUNT_BIG(*) AS matched_rows,
       COUNT(DISTINCT h.user_id) AS unique_listeners
FROM soundflow.listening_history AS h
JOIN soundflow.tracks AS t ON t.track_id = h.track_id
JOIN soundflow.albums AS al ON al.album_id = t.album_id
WHERE al.artist_id = 7;

SELECT COUNT_BIG(*) AS users_without_playlists
FROM soundflow.users AS u
WHERE NOT EXISTS (
    SELECT 1
    FROM soundflow.playlists AS p
    WHERE p.user_id = u.user_id
);

-- Контроль A=C: две стороны EXCEPT. Обе должны дать 0 строк.
;WITH ranked AS (
    SELECT h.user_id, h.track_id, h.played_at,
           ROW_NUMBER() OVER (
               PARTITION BY h.user_id
               ORDER BY h.played_at DESC, h.listen_id DESC
           ) AS rn
    FROM soundflow.listening_history AS h
    WHERE h.user_id BETWEEN 1 AND 250
), a AS (
    SELECT u.user_id, r.track_id, r.played_at
    FROM soundflow.users AS u
    LEFT JOIN ranked AS r
      ON r.user_id = u.user_id AND r.rn = 1
    WHERE u.user_id BETWEEN 1 AND 250
), c AS (
    SELECT u.user_id, last_play.track_id, last_play.played_at
    FROM soundflow.users AS u
    OUTER APPLY (
        SELECT TOP (1) h.track_id, h.played_at
        FROM soundflow.listening_history AS h
        WHERE h.user_id = u.user_id
        ORDER BY h.played_at DESC, h.listen_id DESC
    ) AS last_play
    WHERE u.user_id BETWEEN 1 AND 250
)
SELECT 'A_minus_C' AS discrepancy, x.user_id, x.track_id, x.played_at
FROM (SELECT * FROM a EXCEPT SELECT * FROM c) AS x
UNION ALL
SELECT 'C_minus_A', y.user_id, y.track_id, y.played_at
FROM (SELECT * FROM c EXCEPT SELECT * FROM a) AS y;
GO

SELECT OBJECT_SCHEMA_NAME(i.object_id) AS schema_name,
       OBJECT_NAME(i.object_id) AS table_name,
       i.name AS index_name
FROM sys.indexes AS i
WHERE OBJECT_SCHEMA_NAME(i.object_id) = N'soundflow'
ORDER BY table_name, index_name;
