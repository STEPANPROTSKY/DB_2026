-- Найти все отделы, в которых вообще нет сотрудников
-- Решение: подзапрос с NOT IN для поиска отделов без сотрудников
SELECT
    d.department_id as "ID отдела",
    d.department_name as "Наименование отдела"
FROM
    "HR".departments d
WHERE
    d.department_id NOT IN (
        -- Подзапрос находит все department_id, где есть сотрудники
        SELECT DISTINCT department_id
        FROM "HR".employees
        WHERE department_id IS NOT NULL
        -- IS NOT NULL исключает сотрудников без отдела
    )
    -- NOT IN исключает отделы, где есть сотрудники
ORDER BY
    d.department_name;