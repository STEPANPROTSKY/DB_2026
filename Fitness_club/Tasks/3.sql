-- проверить автопродление и сумму выставленных счетов
-- выводим и те абонементы, срок которых наступит только в следующем месяце
SELECT
    a.full_name AS "Клиент",
    a.title AS "Тариф",
    a.expires AS "Срок оплаты",
    b.amount AS "Сумма",
    CASE
        WHEN b.id IS NULL THEN 'счет пока не выставлен'
        WHEN b.overdue THEN 'просрочен'
        ELSE 'ожидает оплаты'
    END AS "Состояние счета"
FROM club.cards a
-- условие в on отбирает только открытые счета на текущую дату продления
LEFT JOIN club.bills b ON b.membership_id = a.id
    AND b.due_date = a.expires AND b.status = 'open'
WHERE a.auto_renew
ORDER BY a.expires, a.id;
