-- SOUND FLOW / КЕЙС 03. Размножение строк и предагрегация
-- СУБД: SQL Server 2019+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_ss_reset_indexes.sql до эксперимента.

USE SoundFlow;
GO


SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- ШАГ 1. Ошибка подсчёта: после двойного JOIN факты повторяются.
SELECT u.user_id,
       COUNT(h.listen_id) AS wrong_listens,
       COUNT(l.track_id) AS wrong_likes
FROM soundflow.users AS u
LEFT JOIN soundflow.listening_history AS h
  ON h.user_id = u.user_id
 AND h.played_at >= '20250301'
 AND h.played_at <  '20250401'
LEFT JOIN soundflow.likes AS l
  ON l.user_id = u.user_id
WHERE u.user_id BETWEEN 1 AND 8
GROUP BY u.user_id
ORDER BY u.user_id;

-- ШАГ 2. Предагрегирование: один результат каждого факта на пользователя.
;WITH listens_per_user AS (
    SELECT h.user_id, COUNT_BIG(*) AS listens
    FROM soundflow.listening_history AS h
    WHERE h.played_at >= '20250301'
      AND h.played_at <  '20250401'
    GROUP BY h.user_id
), likes_per_user AS (
    SELECT l.user_id, COUNT_BIG(*) AS likes
    FROM soundflow.likes AS l
    GROUP BY l.user_id
)
SELECT u.user_id,
       COALESCE(h.listens, 0) AS listens,
       COALESCE(l.likes, 0) AS likes
FROM soundflow.users AS u
LEFT JOIN listens_per_user AS h ON h.user_id = u.user_id
LEFT JOIN likes_per_user AS l ON l.user_id = u.user_id
WHERE u.user_id BETWEEN 1 AND 8
ORDER BY u.user_id;

-- ШАГ 3. Исправление через DISTINCT тоже корректно, но может быть дороже.
SELECT u.user_id,
       COUNT(DISTINCT h.listen_id) AS correct_listens,
       COUNT(DISTINCT l.track_id) AS correct_likes
FROM soundflow.users AS u
LEFT JOIN soundflow.listening_history AS h
  ON h.user_id = u.user_id
 AND h.played_at >= '20250301'
 AND h.played_at <  '20250401'
LEFT JOIN soundflow.likes AS l
  ON l.user_id = u.user_id
WHERE u.user_id BETWEEN 1 AND 8
GROUP BY u.user_id
ORDER BY u.user_id;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
