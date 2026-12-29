-- проверить число свободных мест по списку участников
-- у пилатеса занято два места из восьми, персональная тренировка свободна
SELECT
    s.title AS "Занятие",
    s.full_name AS "Тренер",
    s.capacity AS "Всего мест",
    COUNT(r.client_id) AS "Записано",
    s.capacity - COUNT(r.client_id) AS "Свободно"
FROM club.schedule s
LEFT JOIN club.roster r ON r.workout_id = s.id
-- считаем номера клиентов, так пустая группа даст ноль
-- группируем по номеру занятия, чтобы не объединять тренировки с одинаковым названием
GROUP BY s.id, s.title, s.full_name, s.capacity, s.begins
ORDER BY s.begins, s.id;
