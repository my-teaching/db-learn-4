-- SoundFlow · PostgreSQL 17+ · BIG
-- Самостоятельный ИНИЦИАЛИЗАТОР: удаляет схему soundflow в текущей БД.
-- Не запускайте SMALL сразу после BIG, если сравниваете планы BIG.

-- ВНИМАНИЕ: очистка ТОЛЬКО учебной схемы soundflow в текущей БД.
-- Не запускайте в базе с чужой схемой soundflow.
BEGIN;
DROP SCHEMA IF EXISTS soundflow CASCADE;
CREATE SCHEMA soundflow;

CREATE TABLE soundflow.users (
    user_id       integer PRIMARY KEY,
    user_name     varchar(60) NOT NULL,
    region        varchar(20) NOT NULL,
    joined_at     date NOT NULL
);
CREATE TABLE soundflow.artists (
    artist_id     integer PRIMARY KEY,
    artist_name   varchar(60) NOT NULL,
    genre         varchar(30) NOT NULL
);
CREATE TABLE soundflow.albums (
    album_id      integer PRIMARY KEY,
    artist_id     integer NOT NULL REFERENCES soundflow.artists(artist_id),
    album_title   varchar(60) NOT NULL
);
CREATE TABLE soundflow.tracks (
    track_id      integer PRIMARY KEY,
    album_id      integer NOT NULL REFERENCES soundflow.albums(album_id),
    track_title   varchar(60) NOT NULL,
    duration_sec  integer NOT NULL
);
CREATE TABLE soundflow.listening_history (
    listen_id      bigint PRIMARY KEY,
    user_id        integer NOT NULL REFERENCES soundflow.users(user_id),
    track_id       integer NOT NULL REFERENCES soundflow.tracks(track_id),
    played_at      timestamp(0) NOT NULL,
    seconds_played integer NOT NULL
);
CREATE TABLE soundflow.likes (
    user_id      integer NOT NULL REFERENCES soundflow.users(user_id),
    track_id     integer NOT NULL REFERENCES soundflow.tracks(track_id),
    liked_at     date NOT NULL,
    PRIMARY KEY (user_id, track_id)
);
CREATE TABLE soundflow.playlists (
    playlist_id   integer PRIMARY KEY,
    user_id       integer NOT NULL REFERENCES soundflow.users(user_id),
    playlist_name varchar(60) NOT NULL
);
CREATE TABLE soundflow.playlist_tracks (
    playlist_id   integer NOT NULL REFERENCES soundflow.playlists(playlist_id),
    track_id      integer NOT NULL REFERENCES soundflow.tracks(track_id),
    added_at      date NOT NULL,
    PRIMARY KEY (playlist_id, track_id)
);

-- 1. Справочники. Формулы фиксированы: повторный запуск даёт те же данные.
INSERT INTO soundflow.users (user_id, user_name, region, joined_at)
SELECT n,
       'Listener ' || lpad(n::text, 5, '0'),
       (ARRAY['North','South','East','West'])[(n % 4) + 1],
       DATE '2024-01-01' + ((n * 7) % 365)
FROM generate_series(1, 6000) AS g(n);

INSERT INTO soundflow.artists (artist_id, artist_name, genre)
SELECT n,
       'Artist ' || lpad(n::text, 4, '0'),
       (ARRAY['Pop','Rock','Jazz','Electronic','Hip-Hop','Classical'])[(n % 6) + 1]
FROM generate_series(1, 180) AS g(n);

INSERT INTO soundflow.albums (album_id, artist_id, album_title)
SELECT n,
       1 + ((n - 1) % 180),
       'Album ' || lpad(n::text, 4, '0')
FROM generate_series(1, 720) AS g(n);

INSERT INTO soundflow.tracks (track_id, album_id, track_title, duration_sec)
SELECT n,
       1 + ((n - 1) % 720),
       'Track ' || lpad(n::text, 5, '0'),
       120 + ((n * 11) % 210)
FROM generate_series(1, 7200) AS g(n);

-- 2. Главная факт-таблица. ~60% событий приходятся на ~5% пользователей;
-- ~45% событий -- на относительно небольшой пул популярных треков.
-- Равномерной статистической независимости не предполагаем.
INSERT INTO soundflow.listening_history
    (listen_id, user_id, track_id, played_at, seconds_played)
SELECT n,
       CASE WHEN n % 10 < 6
            THEN 1 + ((n * 37 + n / 11) % 300)
            ELSE 1 + ((n * 89 + n / 13) % 6000) END,
       CASE WHEN n % 20 < 9
            THEN 1 + ((n * 41 + n / 7) % 600)
            ELSE 1 + ((n * 67 + n / 17) % 7200) END,
       TIMESTAMP '2025-01-01 00:00:00'
           + ((n * 31 + n / 37) % 365) * INTERVAL '1 day'
           + ((n * 73 + n / 19) % 86400) * INTERVAL '1 second',
       30 + ((n * 17) % 230)
FROM generate_series(1, 300000) AS g(n);

-- 3. Независимая связь «пользователь — понравившийся трек».
INSERT INTO soundflow.likes (user_id, track_id, liked_at)
SELECT 1 + ((n - 1) % 6000),
       1 + ((((n - 1) / 6000) * 41 + ((n - 1) % 6000) * 13) % 7200),
       DATE '2025-01-01' + ((n * 17) % 365)
FROM generate_series(1, 36000) AS g(n);

INSERT INTO soundflow.playlists (playlist_id, user_id, playlist_name)
SELECT n,
       1 + ((n * 53 + n / 17) % 6000),
       'Playlist ' || lpad(n::text, 5, '0')
FROM generate_series(1, 2400) AS g(n);

INSERT INTO soundflow.playlist_tracks (playlist_id, track_id, added_at)
SELECT 1 + ((n - 1) / 4),
       1 + ((((n - 1) / 4 + 1) * 13 + ((n - 1) % 4) * 997) % 7200),
       DATE '2025-01-01' + ((n * 5) % 365)
FROM generate_series(1, 9600) AS g(n);
COMMIT;

-- Статистика нужна оптимизатору: выполняем после массовой загрузки.
ANALYZE soundflow.users;
ANALYZE soundflow.artists;
ANALYZE soundflow.albums;
ANALYZE soundflow.tracks;
ANALYZE soundflow.listening_history;
ANALYZE soundflow.likes;
ANALYZE soundflow.playlists;
ANALYZE soundflow.playlist_tracks;

SELECT 'users' AS entity, COUNT(*) AS records FROM soundflow.users
UNION ALL SELECT 'artists', COUNT(*) FROM soundflow.artists
UNION ALL SELECT 'albums', COUNT(*) FROM soundflow.albums
UNION ALL SELECT 'tracks', COUNT(*) FROM soundflow.tracks
UNION ALL SELECT 'listens', COUNT(*) FROM soundflow.listening_history
UNION ALL SELECT 'likes', COUNT(*) FROM soundflow.likes
UNION ALL SELECT 'playlists', COUNT(*) FROM soundflow.playlists
UNION ALL SELECT 'playlist_tracks', COUNT(*) FROM soundflow.playlist_tracks;
