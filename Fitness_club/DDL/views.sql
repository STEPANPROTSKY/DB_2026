BEGIN;
SET LOCAL search_path = club, public;

-- представление хранит запрос. при каждом обращении оно показывает свежие данные
-- состояние абонемента определяем на сегодня, дату возврата показываем только во время паузы
CREATE VIEW cards AS
SELECT
    m.id, m.client_id, c.full_name, p.title, p.kind, p.quota,
    m.starts, m.expires, m.auto_renew, f.until_date,
    CASE
        WHEN m.starts > CURRENT_DATE THEN 'future'
        WHEN m.expires <= CURRENT_DATE THEN 'expired'
        WHEN f.membership_id IS NOT NULL THEN 'frozen'
        ELSE 'active'
    END AS status
FROM membership m
JOIN client c ON c.id = m.client_id
JOIN plan p ON p.id = m.plan_id
-- условие в on сохраняет в результате и абонементы без заморозки
LEFT JOIN membership_freeze f ON f.membership_id = m.id
    AND f.since <= CURRENT_DATE AND f.until_date > CURRENT_DATE;

-- список участников для тренера. отмененные записи в список не входят
CREATE VIEW roster AS
SELECT
    b.workout_id, b.membership_id, m.client_id, c.full_name, b.result
FROM booking b
JOIN membership m ON m.id = b.membership_id
JOIN client c ON c.id = m.client_id
WHERE b.result <> 'cancelled';

-- расписание клуба вместе с количеством свободных мест
CREATE VIEW schedule AS
SELECT
    w.id, w.title, s.trainer_id, t.full_name, w.begins, w.ends, w.format, w.capacity,
    -- count по полю пропускает null, поэтому в пустой группе занято ноль мест
    w.capacity - COUNT(r.workout_id) AS free_places
FROM workout w
JOIN shift s ON s.id = w.shift_id
JOIN trainer t ON t.id = s.trainer_id
LEFT JOIN roster r ON r.workout_id = w.id
WHERE NOT w.cancelled
-- по первичному ключу занятия однозначно определяются все остальные поля из workout
GROUP BY w.id, s.trainer_id, t.full_name;

-- признак просрочки появляется на следующий день после срока оплаты
-- статус открытого счета для этого менять каждый день не нужно
CREATE VIEW bills AS
SELECT
    i.id, i.membership_id, m.client_id, c.full_name,
    i.issued, i.due_date, i.amount, i.status,
    (i.status = 'open' AND i.due_date < CURRENT_DATE) AS overdue
FROM invoice i
JOIN membership m ON m.id = i.membership_id
JOIN client c ON c.id = m.client_id;

COMMIT;
