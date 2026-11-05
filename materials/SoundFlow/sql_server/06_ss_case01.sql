-- SOUND FLOW / КЕЙС 01. Уникальные слушатели: JOIN + DISTINCT против EXISTS
-- СУБД: SQL Server 2019+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_ss_reset_indexes.sql до эксперимента.

USE SoundFlow;
GO


SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- ШАГ 1. Число строк после JOIN и число уникальных пользователей.
SELECT COUNT_BIG(*) AS join_rows,
       COUNT(DISTINCT h.user_id) AS unique_listeners
FROM soundflow.listening_history AS h
JOIN soundflow.tracks AS t
  ON t.track_id = h.track_id
JOIN soundflow.albums AS a
  ON a.album_id = t.album_id
WHERE a.artist_id = 7;

-- ШАГ 2. Вариант A: соединение и DISTINCT.
SELECT DISTINCT h.user_id
FROM soundflow.listening_history AS h
JOIN soundflow.tracks AS t
  ON t.track_id = h.track_id
JOIN soundflow.albums AS a
  ON a.album_id = t.album_id
WHERE a.artist_id = 7;

-- ШАГ 3. Вариант B: проверка существования.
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

-- ШАГ 4. Проверяем, поможет ли индекс событий по треку и пользователю.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'soundflow.listening_history')
      AND name = N'ix_sf_history_track_user'
)
    CREATE INDEX ix_sf_history_track_user
        ON soundflow.listening_history (track_id, user_id);
-- Повторите шаги 2 и 3 с фактическим планом (Ctrl+M).
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
