-- SOUND FLOW / КЕЙС 02. Пользователи без плейлистов: Anti Join и ловушка NULL
-- СУБД: SQL Server 2019+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_ss_reset_indexes.sql до эксперимента.

USE SoundFlow;
GO


SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- ШАГ 1. NOT EXISTS.
SELECT u.user_id
FROM soundflow.users AS u
WHERE NOT EXISTS (
    SELECT 1
    FROM soundflow.playlists AS p
    WHERE p.user_id = u.user_id
);

-- ШАГ 2. LEFT JOIN + IS NULL.
SELECT u.user_id
FROM soundflow.users AS u
LEFT JOIN soundflow.playlists AS p
  ON p.user_id = u.user_id
WHERE p.playlist_id IS NULL;

-- ШАГ 3. Индекс для проверок по user_id.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'soundflow.playlists')
      AND name = N'ix_sf_playlists_user'
)
    CREATE INDEX ix_sf_playlists_user
        ON soundflow.playlists (user_id);

-- ШАГ 4. Два запроса отличаются из-за трёхзначной логики NULL.
SELECT 1 AS candidate
WHERE 1 NOT IN (2, NULL); -- 0 строк.

SELECT 1 AS candidate
WHERE NOT EXISTS (
    SELECT 1
    FROM (VALUES (2), (NULL)) AS v(user_id)
    WHERE v.user_id = 1
); -- 1 строка.

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
