-- Мини-демонстрации JOIN (без базы SoundFlow).
-- Выполняйте ОДИН выделенный запрос за раз.

-- ПРИМЕР 1. LEFT JOIN: пять строк, несмотря на трёх пользователей.
;WITH users(user_id, name) AS (
    SELECT * FROM (VALUES (1, 'Anna'), (2, 'Boris'), (3, 'Daria')) AS x(user_id, name)
), listens(listen_id, user_id) AS (
    SELECT * FROM (VALUES (101, 1), (102, 1), (103, 1), (104, 2)) AS x(listen_id, user_id)
)
SELECT u.name, l.listen_id
FROM users AS u
LEFT JOIN listens AS l
  ON l.user_id = u.user_id
ORDER BY u.user_id, l.listen_id;

-- ПРИМЕР 2. EXISTS возвращает только пользователей с событиями.
;WITH users(user_id, name) AS (
    SELECT * FROM (VALUES (1, 'Anna'), (2, 'Boris'), (3, 'Daria')) AS x(user_id, name)
), listens(listen_id, user_id) AS (
    SELECT * FROM (VALUES (101, 1), (102, 1), (103, 1), (104, 2)) AS x(listen_id, user_id)
)
SELECT u.name
FROM users AS u
WHERE EXISTS (
    SELECT 1 FROM listens AS l
    WHERE l.user_id = u.user_id
)
ORDER BY u.name;

-- ПРИМЕР 3. NOT EXISTS возвращает Daria.
;WITH users(user_id, name) AS (
    SELECT * FROM (VALUES (1, 'Anna'), (2, 'Boris'), (3, 'Daria')) AS x(user_id, name)
), listens(listen_id, user_id) AS (
    SELECT * FROM (VALUES (101, 1), (102, 1), (103, 1), (104, 2)) AS x(listen_id, user_id)
)
SELECT u.name
FROM users AS u
WHERE NOT EXISTS (
    SELECT 1 FROM listens AS l
    WHERE l.user_id = u.user_id
);

-- ПРИМЕР 4. JOIN двух дочерних фактов: 3 × 2 = 6 строк.
;WITH listens(listen_id, user_id) AS (
    SELECT * FROM (VALUES (101, 1), (102, 1), (103, 1)) AS x(listen_id, user_id)
), likes(user_id, track_id) AS (
    SELECT * FROM (VALUES (1, 11), (1, 12)) AS x(user_id, track_id)
)
SELECT COUNT(*) AS joined_rows,
       COUNT(DISTINCT l.listen_id) AS actual_listens,
       COUNT(DISTINCT k.track_id) AS actual_likes
FROM listens AS l
JOIN likes AS k
  ON k.user_id = l.user_id;
