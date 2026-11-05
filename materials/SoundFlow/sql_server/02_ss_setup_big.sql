-- SoundFlow · SQL Server 2019+ · BIG
-- Самостоятельный ИНИЦИАЛИЗАТОР. Запуск целиком в SSMS.
-- Для анализа планов включите «Включить фактический план» (Ctrl+M).

-- ВНИМАНИЕ: сценарий создаёт/использует БД SoundFlow и пересоздаёт
-- ТОЛЬКО 8 учебных таблиц в схеме soundflow. Другие схемы не трогает.
IF DB_ID(N'SoundFlow') IS NULL
BEGIN
    CREATE DATABASE SoundFlow;
END;
GO
USE SoundFlow;
GO
IF SCHEMA_ID(N'soundflow') IS NULL
    EXEC(N'CREATE SCHEMA soundflow');
GO
DROP TABLE IF EXISTS soundflow.playlist_tracks;
DROP TABLE IF EXISTS soundflow.playlists;
DROP TABLE IF EXISTS soundflow.likes;
DROP TABLE IF EXISTS soundflow.listening_history;
DROP TABLE IF EXISTS soundflow.tracks;
DROP TABLE IF EXISTS soundflow.albums;
DROP TABLE IF EXISTS soundflow.artists;
DROP TABLE IF EXISTS soundflow.users;
GO
CREATE TABLE soundflow.users (
    user_id       int NOT NULL PRIMARY KEY,
    user_name     varchar(60) NOT NULL,
    region        varchar(20) NOT NULL,
    joined_at     date NOT NULL
);
CREATE TABLE soundflow.artists (
    artist_id     int NOT NULL PRIMARY KEY,
    artist_name   varchar(60) NOT NULL,
    genre         varchar(30) NOT NULL
);
CREATE TABLE soundflow.albums (
    album_id      int NOT NULL PRIMARY KEY,
    artist_id     int NOT NULL REFERENCES soundflow.artists(artist_id),
    album_title   varchar(60) NOT NULL
);
CREATE TABLE soundflow.tracks (
    track_id      int NOT NULL PRIMARY KEY,
    album_id      int NOT NULL REFERENCES soundflow.albums(album_id),
    track_title   varchar(60) NOT NULL,
    duration_sec  int NOT NULL
);
CREATE TABLE soundflow.listening_history (
    listen_id      bigint NOT NULL PRIMARY KEY,
    user_id        int NOT NULL REFERENCES soundflow.users(user_id),
    track_id       int NOT NULL REFERENCES soundflow.tracks(track_id),
    played_at      datetime2(0) NOT NULL,
    seconds_played int NOT NULL
);
CREATE TABLE soundflow.likes (
    user_id      int NOT NULL REFERENCES soundflow.users(user_id),
    track_id     int NOT NULL REFERENCES soundflow.tracks(track_id),
    liked_at     date NOT NULL,
    CONSTRAINT PK_soundflow_likes PRIMARY KEY(user_id, track_id)
);
CREATE TABLE soundflow.playlists (
    playlist_id   int NOT NULL PRIMARY KEY,
    user_id       int NOT NULL REFERENCES soundflow.users(user_id),
    playlist_name varchar(60) NOT NULL
);
CREATE TABLE soundflow.playlist_tracks (
    playlist_id   int NOT NULL REFERENCES soundflow.playlists(playlist_id),
    track_id      int NOT NULL REFERENCES soundflow.tracks(track_id),
    added_at      date NOT NULL,
    CONSTRAINT PK_soundflow_playlist_tracks PRIMARY KEY(playlist_id, track_id)
);
GO
;WITH digits(d) AS (
    SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS x(d)
), tally(n) AS (
    SELECT TOP (6000)
           ROW_NUMBER() OVER (
               ORDER BY d6.d, d5.d, d4.d, d3.d, d2.d, d1.d
           )
    FROM digits AS d1
    CROSS JOIN digits AS d2
    CROSS JOIN digits AS d3
    CROSS JOIN digits AS d4
    CROSS JOIN digits AS d5
    CROSS JOIN digits AS d6
)
INSERT INTO soundflow.users (user_id, user_name, region, joined_at)
SELECT CAST(n AS int),
       'Listener ' + RIGHT('00000' + CAST(n AS varchar(12)), 5),
       CASE n % 4 WHEN 0 THEN 'North' WHEN 1 THEN 'South'
                     WHEN 2 THEN 'East' ELSE 'West' END,
       DATEADD(DAY, CAST((n * 7) % 365 AS int), CONVERT(date, '20240101', 112))
FROM tally;
GO

;WITH digits(d) AS (
    SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS x(d)
), tally(n) AS (
    SELECT TOP (180)
           ROW_NUMBER() OVER (
               ORDER BY d6.d, d5.d, d4.d, d3.d, d2.d, d1.d
           )
    FROM digits AS d1
    CROSS JOIN digits AS d2
    CROSS JOIN digits AS d3
    CROSS JOIN digits AS d4
    CROSS JOIN digits AS d5
    CROSS JOIN digits AS d6
)
INSERT INTO soundflow.artists (artist_id, artist_name, genre)
SELECT CAST(n AS int),
       'Artist ' + RIGHT('0000' + CAST(n AS varchar(12)), 4),
       CASE n % 6 WHEN 0 THEN 'Pop' WHEN 1 THEN 'Rock'
          WHEN 2 THEN 'Jazz' WHEN 3 THEN 'Electronic'
          WHEN 4 THEN 'Hip-Hop' ELSE 'Classical' END
FROM tally;
GO

;WITH digits(d) AS (
    SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS x(d)
), tally(n) AS (
    SELECT TOP (720)
           ROW_NUMBER() OVER (
               ORDER BY d6.d, d5.d, d4.d, d3.d, d2.d, d1.d
           )
    FROM digits AS d1
    CROSS JOIN digits AS d2
    CROSS JOIN digits AS d3
    CROSS JOIN digits AS d4
    CROSS JOIN digits AS d5
    CROSS JOIN digits AS d6
)
INSERT INTO soundflow.albums (album_id, artist_id, album_title)
SELECT CAST(n AS int),
       CAST(1 + ((n - 1) % 180) AS int),
       'Album ' + RIGHT('0000' + CAST(n AS varchar(12)), 4)
FROM tally;
GO

;WITH digits(d) AS (
    SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS x(d)
), tally(n) AS (
    SELECT TOP (7200)
           ROW_NUMBER() OVER (
               ORDER BY d6.d, d5.d, d4.d, d3.d, d2.d, d1.d
           )
    FROM digits AS d1
    CROSS JOIN digits AS d2
    CROSS JOIN digits AS d3
    CROSS JOIN digits AS d4
    CROSS JOIN digits AS d5
    CROSS JOIN digits AS d6
)
INSERT INTO soundflow.tracks (track_id, album_id, track_title, duration_sec)
SELECT CAST(n AS int),
       CAST(1 + ((n - 1) % 720) AS int),
       'Track ' + RIGHT('00000' + CAST(n AS varchar(12)), 5),
       CAST(120 + ((n * 11) % 210) AS int)
FROM tally;
GO

;WITH digits(d) AS (
    SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS x(d)
), tally(n) AS (
    SELECT TOP (300000)
           ROW_NUMBER() OVER (
               ORDER BY d6.d, d5.d, d4.d, d3.d, d2.d, d1.d
           )
    FROM digits AS d1
    CROSS JOIN digits AS d2
    CROSS JOIN digits AS d3
    CROSS JOIN digits AS d4
    CROSS JOIN digits AS d5
    CROSS JOIN digits AS d6
)
-- Большинство прослушиваний намеренно приходится на активных слушателей
-- и небольшой пул треков: демонстрация неравномерной кардинальности.
INSERT INTO soundflow.listening_history
    (listen_id, user_id, track_id, played_at, seconds_played)
SELECT n,
       CAST(CASE WHEN n % 10 < 6
              THEN 1 + ((n * 37 + n / 11) % 300)
              ELSE 1 + ((n * 89 + n / 13) % 6000) END AS int),
       CAST(CASE WHEN n % 20 < 9
              THEN 1 + ((n * 41 + n / 7) % 600)
              ELSE 1 + ((n * 67 + n / 17) % 7200) END AS int),
       DATEADD(SECOND, CAST((n * 73 + n / 19) % 86400 AS int),
           DATEADD(DAY, CAST((n * 31 + n / 37) % 365 AS int),
               CONVERT(datetime2(0), '2025-01-01T00:00:00', 126))),
       CAST(30 + ((n * 17) % 230) AS int)
FROM tally;
GO

;WITH digits(d) AS (
    SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS x(d)
), tally(n) AS (
    SELECT TOP (36000)
           ROW_NUMBER() OVER (
               ORDER BY d6.d, d5.d, d4.d, d3.d, d2.d, d1.d
           )
    FROM digits AS d1
    CROSS JOIN digits AS d2
    CROSS JOIN digits AS d3
    CROSS JOIN digits AS d4
    CROSS JOIN digits AS d5
    CROSS JOIN digits AS d6
)
INSERT INTO soundflow.likes (user_id, track_id, liked_at)
SELECT CAST(1 + ((n - 1) % 6000) AS int),
       CAST(1 + ((((n - 1) / 6000) * 41
                  + ((n - 1) % 6000) * 13) % 7200) AS int),
       DATEADD(DAY, CAST((n * 17) % 365 AS int), CONVERT(date, '20250101', 112))
FROM tally;
GO

;WITH digits(d) AS (
    SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS x(d)
), tally(n) AS (
    SELECT TOP (2400)
           ROW_NUMBER() OVER (
               ORDER BY d6.d, d5.d, d4.d, d3.d, d2.d, d1.d
           )
    FROM digits AS d1
    CROSS JOIN digits AS d2
    CROSS JOIN digits AS d3
    CROSS JOIN digits AS d4
    CROSS JOIN digits AS d5
    CROSS JOIN digits AS d6
)
INSERT INTO soundflow.playlists (playlist_id, user_id, playlist_name)
SELECT CAST(n AS int),
       CAST(1 + ((n * 53 + n / 17) % 6000) AS int),
       'Playlist ' + RIGHT('00000' + CAST(n AS varchar(12)), 5)
FROM tally;
GO

;WITH digits(d) AS (
    SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS x(d)
), tally(n) AS (
    SELECT TOP (9600)
           ROW_NUMBER() OVER (
               ORDER BY d6.d, d5.d, d4.d, d3.d, d2.d, d1.d
           )
    FROM digits AS d1
    CROSS JOIN digits AS d2
    CROSS JOIN digits AS d3
    CROSS JOIN digits AS d4
    CROSS JOIN digits AS d5
    CROSS JOIN digits AS d6
)
INSERT INTO soundflow.playlist_tracks (playlist_id, track_id, added_at)
SELECT CAST(1 + ((n - 1) / 4) AS int),
       CAST(1 + (((((n - 1) / 4) + 1) * 13
                 + ((n - 1) % 4) * 997) % 7200) AS int),
       DATEADD(DAY, CAST((n * 5) % 365 AS int), CONVERT(date, '20250101', 112))
FROM tally;
GO

-- Статистика после загрузки: обновляется для выбора планов.
UPDATE STATISTICS soundflow.users WITH FULLSCAN;
UPDATE STATISTICS soundflow.artists WITH FULLSCAN;
UPDATE STATISTICS soundflow.albums WITH FULLSCAN;
UPDATE STATISTICS soundflow.tracks WITH FULLSCAN;
UPDATE STATISTICS soundflow.listening_history WITH FULLSCAN;
UPDATE STATISTICS soundflow.likes WITH FULLSCAN;
UPDATE STATISTICS soundflow.playlists WITH FULLSCAN;
UPDATE STATISTICS soundflow.playlist_tracks WITH FULLSCAN;
GO
SELECT 'users' AS entity, COUNT_BIG(*) AS records FROM soundflow.users
UNION ALL SELECT 'artists', COUNT_BIG(*) FROM soundflow.artists
UNION ALL SELECT 'albums', COUNT_BIG(*) FROM soundflow.albums
UNION ALL SELECT 'tracks', COUNT_BIG(*) FROM soundflow.tracks
UNION ALL SELECT 'listens', COUNT_BIG(*) FROM soundflow.listening_history
UNION ALL SELECT 'likes', COUNT_BIG(*) FROM soundflow.likes
UNION ALL SELECT 'playlists', COUNT_BIG(*) FROM soundflow.playlists
UNION ALL SELECT 'playlist_tracks', COUNT_BIG(*) FROM soundflow.playlist_tracks;
GO
