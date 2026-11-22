-- Для каждого сотрудника найти его отдел и отдел его начальника. Если у начальника нет отдела, все равно вывести сотрудника.
-- Решение: Self-Join (таблица employees присоединяется к самой себе) + LEFT JOIN для работы с иерархией
SELECT
    e.first_name as "Имя сотрудника",
    e.last_name as "Фамилия сотрудника",
    d.department_name as "Отдел сотрудника",
    m.first_name as "Имя начальника",
    m.last_name as "Фамилия начальника",
    d2.department_name as "Отдел начальника"
FROM
    "HR".employees e
    -- e = текущий сотрудник
LEFT JOIN
    "HR".departments d on e.department_id = d.department_id
    -- Находим отдел сотрудника
LEFT JOIN
    "HR".employees m on e.manager_id = m.employee_id
    -- m = начальник (это тоже employees, Self-Join!)
LEFT JOIN
    "HR".departments d2 on m.department_id = d2.department_id
    -- d2 = отдел начальника
ORDER BY
    e.last_name;