-- Вывести список всех сотрудников и список всех локаций. Если сотрудник не привязан к локации, его имя должно быть, а локация — NULL
-- Решение: FULL OUTER JOIN показывает данные из обеих таблиц, даже если нет совпадений
SELECT
    e.first_name as "Имя",
    e.last_name as "Фамилия",
    l.city as "Город",
    l.street_address as "Адрес"
FROM
    "HR".employees e
FULL OUTER JOIN
    -- FULL OUTER JOIN показывает: все сотрудники ИЛИ все отделы
    "HR".departments d on e.department_id = d.department_id
FULL OUTER JOIN
    -- Второй FULL OUTER JOIN показывает: предыдущие результаты ИЛИ все локации
    "HR".locations l on d.location_id = l.location_id
WHERE
    e.employee_id IS NOT NULL OR l.location_id IS NOT NULL
    -- Фильтруем: оставляем строки, где есть сотрудник или локация (убираем строки со всеми NULL)
ORDER BY
    e.last_name, l.city;