-- SoundFlow / контроль перед демонстрациями / PostgreSQL 17+
-- Скрипт НЕ меняет данные. SMALL и BIG дают разные контрольные значения.
SELECT 'users' AS entity, COUNT(*) AS rows FROM soundflow.users
UNION ALL SELECT 'artists', COUNT(*) FROM soundflow.artists
UNION ALL SELECT 'albums', COUNT(*) FROM soundflow.albums
UNION ALL SELECT 'tracks', COUNT(*) FROM soundflow.tracks
UNION ALL SELECT 'listening_history', COUNT(*) FROM soundflow.listening_history
UNION ALL SELECT 'likes', COUNT(*) FROM soundflow.likes
UNION ALL SELECT 'playlists', COUNT(*) FROM soundflow.playlists
UNION ALL SELECT 'playlist_tracks', COUNT(*) FROM soundflow.playlist_tracks;

-- Основные измеряемые инварианты.
SELECT COUNT(*) AS march_listens
FROM soundflow.listening_history AS h
WHERE h.played_at >= TIMESTAMP '2025-03-01'
  AND h.played_at <  TIMESTAMP '2025-04-01';

SELECT COUNT(*) AS matched_rows,
       COUNT(DISTINCT h.user_id) AS unique_listeners
FROM soundflow.listening_history AS h
JOIN soundflow.tracks AS t ON t.track_id = h.track_id
JOIN soundflow.albums AS al ON al.album_id = t.album_id
WHERE al.artist_id = 7;

SELECT COUNT(*) AS users_without_playlists
FROM soundflow.users AS u
WHERE NOT EXISTS (
    SELECT 1 FROM soundflow.playlists AS p
    WHERE p.user_id = u.user_id
);

-- Проверка главного инварианта кейса 7: результат ROW_NUMBER = LATERAL.
-- Сравниваем НЕ время, а значения, включая NULL у пользователей без событий.
WITH ranked AS (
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
    LEFT JOIN LATERAL (
        SELECT h.track_id, h.played_at
        FROM soundflow.listening_history AS h
        WHERE h.user_id = u.user_id
        ORDER BY h.played_at DESC, h.listen_id DESC
        LIMIT 1
    ) AS last_play ON TRUE
    WHERE u.user_id BETWEEN 1 AND 250
)
SELECT COUNT(*) AS discrepancies_A_C
FROM a
JOIN c USING (user_id)
WHERE a.track_id IS DISTINCT FROM c.track_id
   OR a.played_at IS DISTINCT FROM c.played_at;
-- Ожидается discrepancies_A_C = 0 для SMALL и BIG.

-- Как узнать, какие дополнительные индексы остались после опытов:
SELECT indexname
FROM pg_indexes
WHERE schemaname = 'soundflow'
ORDER BY indexname;
