-- SOUND FLOW / КЕЙС 05. Возвращаемся к SARGability: месяц прослушивания
-- СУБД: SQL Server 2019+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_ss_reset_indexes.sql до эксперимента.

USE SoundFlow;
GO


SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- ШАГ 1. Функции над колонкой даты.
SELECT COUNT_BIG(*) AS march_listens
FROM soundflow.listening_history AS h
WHERE YEAR(h.played_at) = 2025
  AND MONTH(h.played_at) = 3;

-- ШАГ 2. Полуоткрытый диапазон.
SELECT COUNT_BIG(*) AS march_listens
FROM soundflow.listening_history AS h
WHERE h.played_at >= '20250301'
  AND h.played_at <  '20250401';

-- ШАГ 3. Добавим индекс для проверки гипотезы.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'soundflow.listening_history')
      AND name = N'ix_sf_history_played'
)
    CREATE INDEX ix_sf_history_played
        ON soundflow.listening_history (played_at);

-- ШАГ 4. Снова шаги 1 и 2: Seek Predicate vs Predicate.
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
