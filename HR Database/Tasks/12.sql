-- Найти сотрудников, которые возвращались на одну и ту же должность дважды (использовать HAVING с COUNT и GROUP BY)
-- Решение: GROUP BY по job_id + HAVING COUNT(*) >= 2 для поиска повторений одной должности
SELECT
    e.first_name as "Имя",
    e.last_name as "Фамилия",
    e.employee_id as "ID сотрудника",
    jh.job_id as "ID должности",
    COUNT(*) as "Количество возвращений"
    -- COUNT(*) - считает количество записей в job_history для каждого (сотрудник, должность)
FROM
    "HR".employees e
INNER JOIN
    "HR".job_history jh on e.employee_id = jh.employee_id
GROUP BY
    e.employee_id, e.first_name, e.last_name, jh.job_id
    -- GROUP BY по (сотрудник, должность) - группируем записи по этой комбинации
HAVING
    COUNT(*) >= 2
    -- HAVING COUNT(*) >= 2 - фильтруем группы, где одна должность встречается 2+ раза
ORDER BY
    e.last_name, jh.job_id;