-- Посчитать суммарную зарплату и количество сотрудников по городам, исключив города, где работает меньше 2 человек.
-- Решение: GROUP BY с HAVING для фильтрации по количеству сотрудников
SELECT
    l.city as "Город",
    sum(e.salary) as "Суммарная зарплата",
    count(e.employee_id) as "Количество сотрудников"
FROM
    "HR".employees e
LEFT JOIN
    "HR".departments d on e.department_id = d.department_id
LEFT JOIN
    "HR".locations l on d.location_id = l.location_id
GROUP BY
    l.city
HAVING
    count(e.employee_id) >= 2
    -- HAVING фильтрует только города, где работает 2 и более человек
ORDER BY
    "Суммарная зарплата" DESC;