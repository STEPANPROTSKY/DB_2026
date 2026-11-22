-- Вывести для каждого города самого высокооплачиваемого сотрудника (использовать JOIN с агрегирующим подзапросом).
-- Решение: подзапрос находит MAX зарплату по каждому городу, затем основной запрос находит сотрудников с этой зарплатой
SELECT
    l.city as "Город",
    e.first_name as "Имя",
    e.last_name as "Фамилия",
    e.salary as "Зарплата"
FROM
    "HR".employees e
INNER JOIN
    "HR".departments d on e.department_id = d.department_id
INNER JOIN
    "HR".locations l on d.location_id = l.location_id
INNER JOIN (
    -- Подзапрос: агрегирующий подзапрос для нахождения максимальной зарплаты по каждому городу
    SELECT
        l2.location_id,
        MAX(e2.salary) as max_salary
        -- MAX(e2.salary) - максимальная зарплата в каждом городе
    FROM
        "HR".employees e2
    INNER JOIN
        "HR".departments d2 on e2.department_id = d2.department_id
    INNER JOIN
        "HR".locations l2 on d2.location_id = l2.location_id
    GROUP BY
        l2.location_id
        -- GROUP BY location_id - группируем по городу
) max_salaries ON l.location_id = max_salaries.location_id AND e.salary = max_salaries.max_salary
    -- JOIN условие: совпадают location_id И зарплата равна максимальной
ORDER BY
    l.city;