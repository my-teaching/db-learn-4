-- SOUND FLOW / КЕЙС 07. Последнее прослушивание: ROW_NUMBER, APPLY, scalar
-- СУБД: SQL Server 2019+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_ss_reset_indexes.sql до эксперимента.

USE SoundFlow;
GO


SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- A. ROW_NUMBER: последнее событие на пользователя с устойчивым tie-breaker.
;WITH ranked AS (
    SELECT h.user_id, h.track_id, h.played_at, h.listen_id,
           ROW_NUMBER() OVER (
               PARTITION BY h.user_id
               ORDER BY h.played_at DESC, h.listen_id DESC
           ) AS rn
    FROM soundflow.listening_history AS h
    WHERE h.user_id BETWEEN 1 AND 250
)
SELECT u.user_id, r.track_id, r.played_at
FROM soundflow.users AS u
LEFT JOIN ranked AS r
  ON r.user_id = u.user_id AND r.rn = 1
WHERE u.user_id BETWEEN 1 AND 250
ORDER BY u.user_id;

-- B. DISTINCT ON отсутствует в T-SQL. Сравниваем A/C/D, не имитируем B.

-- C. OUTER APPLY: для каждого пользователя TOP(1), если есть событие.
SELECT u.user_id, recent.track_id, recent.played_at
FROM soundflow.users AS u
OUTER APPLY (
    SELECT TOP (1) h.track_id, h.played_at
    FROM soundflow.listening_history AS h
    WHERE h.user_id = u.user_id
    ORDER BY h.played_at DESC, h.listen_id DESC
) AS recent
WHERE u.user_id BETWEEN 1 AND 250
ORDER BY u.user_id;

-- D. Скалярные коррелированные подзапросы в SELECT.
SELECT u.user_id,
       (
           SELECT TOP (1) h.track_id
           FROM soundflow.listening_history AS h
           WHERE h.user_id = u.user_id
           ORDER BY h.played_at DESC, h.listen_id DESC
       ) AS track_id,
       (
           SELECT TOP (1) h.played_at
           FROM soundflow.listening_history AS h
           WHERE h.user_id = u.user_id
           ORDER BY h.played_at DESC, h.listen_id DESC
       ) AS played_at
FROM soundflow.users AS u
WHERE u.user_id BETWEEN 1 AND 250
ORDER BY u.user_id;

-- Индекс: сначала сравнить без него, потом создать и повторить A/C/D.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'soundflow.listening_history')
      AND name = N'ix_sf_history_user_latest'
)
    CREATE INDEX ix_sf_history_user_latest
        ON soundflow.listening_history
           (user_id, played_at DESC, listen_id DESC)
        INCLUDE (track_id);

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
