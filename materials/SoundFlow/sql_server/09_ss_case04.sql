-- SOUND FLOW / КЕЙС 04. Алгоритмы соединения: Nested Loops, Hash Match, Merge Join
-- СУБД: SQL Server 2019+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_ss_reset_indexes.sql до эксперимента.

USE SoundFlow;
GO


SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- ШАГ 1. Анализируем фактический план соединения нескольких таблиц.
SELECT h.user_id,
       h.played_at,
       t.track_title,
       a.artist_name
FROM soundflow.listening_history AS h
JOIN soundflow.tracks AS t
  ON t.track_id = h.track_id
JOIN soundflow.albums AS al
  ON al.album_id = t.album_id
JOIN soundflow.artists AS a
  ON a.artist_id = al.artist_id
WHERE a.artist_id = 7
  AND h.played_at >= '20250301'
  AND h.played_at <  '20250401';

-- ШАГ 2. Индекс по треку и времени; используем INCLUDE для выдаваемой колонки.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'soundflow.listening_history')
      AND name = N'ix_sf_history_track_date'
)
    CREATE INDEX ix_sf_history_track_date
        ON soundflow.listening_history (track_id, played_at)
        INCLUDE (user_id);

-- ШАГ 3. Повторите шаг 1 и сравните Actual Rows, Number of Executions,
-- Logical Reads и выбор Nested Loops / Hash Match / Merge Join.
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
