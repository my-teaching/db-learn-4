-- Мини-демонстрации JOIN (без базы SoundFlow).
-- Выполняйте ОДИН выделенный запрос за раз.

-- ПРИМЕР 1. Три слушателя и четыре события: JOIN возвращает событие,
-- а не обязательно одну строку на слушателя.
WITH users(user_id, name) AS (
    VALUES (1, 'Anna'), (2, 'Boris'), (3, 'Daria')
), listens(listen_id, user_id) AS (
    VALUES (101, 1), (102, 1), (103, 1), (104, 2)
)
SELECT u.name, l.listen_id
FROM users AS u
LEFT JOIN listens AS l
  ON l.user_id = u.user_id
ORDER BY u.user_id, l.listen_id;
-- Результат: Anna ×3, Boris ×1, Daria ×1 с NULL = 5 строк.

-- ПРИМЕР 2. «Слушал хотя бы раз»: JOIN+DISTINCT и EXISTS совпадают.
WITH users(user_id, name) AS (
    VALUES (1, 'Anna'), (2, 'Boris'), (3, 'Daria')
), listens(listen_id, user_id) AS (
    VALUES (101, 1), (102, 1), (103, 1), (104, 2)
)
SELECT u.name
FROM users AS u
WHERE EXISTS (
    SELECT 1 FROM listens AS l
    WHERE l.user_id = u.user_id
)
ORDER BY u.name;
-- Anna, Boris.

-- ПРИМЕР 3. «Не слушал ни разу»: NOT EXISTS.
WITH users(user_id, name) AS (
    VALUES (1, 'Anna'), (2, 'Boris'), (3, 'Daria')
), listens(listen_id, user_id) AS (
    VALUES (101, 1), (102, 1), (103, 1), (104, 2)
)
SELECT u.name
FROM users AS u
WHERE NOT EXISTS (
    SELECT 1 FROM listens AS l
    WHERE l.user_id = u.user_id
);
-- Daria.

-- ПРИМЕР 4. Ловушка многократных соединений (3 события × 2 лайка).
WITH listens(listen_id, user_id) AS (
    VALUES (101, 1), (102, 1), (103, 1)
), likes(user_id, track_id) AS (
    VALUES (1, 11), (1, 12)
)
SELECT COUNT(*) AS joined_rows,
       COUNT(DISTINCT l.listen_id) AS actual_listens,
       COUNT(DISTINCT k.track_id) AS actual_likes
FROM listens AS l
JOIN likes AS k
  ON k.user_id = l.user_id;
-- joined_rows=6, actual_listens=3, actual_likes=2.
