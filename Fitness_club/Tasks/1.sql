-- показать клиентов, их покупки и последний доступный день каждого абонемента
-- после загрузки будет шесть строк. у елены две покупки, у марии ни одной
SELECT
    c.full_name AS "Клиент",
    a.title AS "Тариф",
    a.starts AS "Начало",
    a.expires - 1 AS "Последний день",
    a.until_date AS "Возврат после паузы",
    a.status AS "Состояние"
FROM club.client c
-- left join сохраняет клиентов без покупок, у них поля абонемента пустые
LEFT JOIN club.cards a ON a.client_id = c.id
ORDER BY c.full_name, a.starts, a.id;
