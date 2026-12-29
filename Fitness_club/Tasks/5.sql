-- сравнить загрузку всех тренеров за неделю первого занятия
-- у олега (60 + 30) / 240 * 100 = 37,5 процента
-- у ирины занятие отменено, поэтому ноль. у антона нет смен, поэтому null
SELECT
    t.full_name AS "Тренер",
    club.get_trainer_schedule_load(
        t.id,
        (SELECT MIN(begins)::date FROM club.schedule)
    ) AS "Загрузка, %"
FROM club.trainer t
ORDER BY t.full_name;
