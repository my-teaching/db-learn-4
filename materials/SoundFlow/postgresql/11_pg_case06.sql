-- SOUND FLOW / КЕЙС 06. Топ-3 трека каждого исполнителя: агрегация и окно
-- СУБД: PostgreSQL 17+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_pg_reset_indexes.sql до эксперимента.


-- ШАГ 1. Сначала посчитать прослушивания на уровне (исполнитель, трек).
-- ШАГ 2. Затем пронумеровать треки внутри исполнителя по популярности.
EXPLAIN (ANALYZE, BUFFERS)
WITH plays AS (
    SELECT al.artist_id,
           h.track_id,
           COUNT(*) AS play_count
    FROM soundflow.listening_history AS h
    JOIN soundflow.tracks AS t
      ON t.track_id = h.track_id
    JOIN soundflow.albums AS al
      ON al.album_id = t.album_id
    GROUP BY al.artist_id, h.track_id
), ranked AS (
    SELECT artist_id,
           track_id,
           play_count,
           ROW_NUMBER() OVER (
               PARTITION BY artist_id
               ORDER BY play_count DESC, track_id
           ) AS rn
    FROM plays
)
SELECT artist_id, track_id, play_count, rn
FROM ranked
WHERE rn <= 3
ORDER BY artist_id, rn;

-- ШАГ 3. Сравните число фактов, агрегированных треков и строк результата.
-- Увидели Sort/WindowAgg? Это возможные операторы, не обязательная форма.
