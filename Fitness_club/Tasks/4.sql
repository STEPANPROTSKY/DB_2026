-- получить посещаемость елены за месяц первого занятия
-- в учебных данных останется только пилатес, обе отмены исключены
SELECT
    v.title AS "Занятие",
    v.begins AS "Начало",
    v.result AS "Результат",
    v.unexcused AS "Неявка без причины"
FROM club.get_client_visits(
    -- номер клиента находим по телефону, чтобы не зависеть от порядка добавления
    (SELECT id FROM club.client WHERE mobile = '+79001112233'),
    (SELECT MIN(begins)::date FROM club.schedule WHERE title = 'Пилатес')
) v
ORDER BY v.begins;
