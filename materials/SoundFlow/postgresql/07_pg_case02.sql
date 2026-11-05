-- SOUND FLOW / КЕЙС 02. Пользователи без плейлистов: Anti Join и ловушка NULL
-- СУБД: PostgreSQL 17+
-- Работаем совместно: результат → гипотеза → план → проверка.
-- Сначала выполните setup и 03_*_checks.sql;
-- для чистого сравнения применяйте 04_pg_reset_indexes.sql до эксперимента.


-- ШАГ 1. Вариант A. NOT EXISTS: не найдено ни одной связанной строки.
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.user_id
FROM soundflow.users AS u
WHERE NOT EXISTS (
    SELECT 1
    FROM soundflow.playlists AS p
    WHERE p.user_id = u.user_id
);

-- ШАГ 2. Вариант B. LEFT JOIN + проверка отсутствия правой строки.
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.user_id
FROM soundflow.users AS u
LEFT JOIN soundflow.playlists AS p
  ON p.user_id = u.user_id
WHERE p.playlist_id IS NULL;

-- ШАГ 3. Полезный индекс: он не отменяет чтение всех внешних пользователей.
CREATE INDEX IF NOT EXISTS ix_sf_playlists_user
    ON soundflow.playlists (user_id);
ANALYZE soundflow.playlists;
-- Повторите шаги 1 и 2 и оцените план.

-- ШАГ 4. Ловушка NOT IN c NULL. Это иллюстрация без изменения таблиц.
SELECT 1 AS candidate
WHERE 1 NOT IN (2, NULL); -- Результат: 0 строк (UNKNOWN).

SELECT 1 AS candidate
WHERE NOT EXISTS (
    SELECT 1
    FROM (VALUES (2), (NULL)) AS v(user_id)
    WHERE v.user_id = 1
); -- Результат: 1 строка.
