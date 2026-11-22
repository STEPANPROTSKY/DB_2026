-- Вывести отделы, в которых работают сотрудники более чем из 3 разных стран (через цепочку JOIN).
-- Решение: цепочка JOIN (сотрудник → отдел → локация → страна) + COUNT(DISTINCT) для подсчета стран
SELECT
    d.department_name as "Отдел",
    count(DISTINCT c.country_id) as "Количество стран"
    -- COUNT(DISTINCT c.country_id) - считает уникальные страны в каждом отделе
FROM
    "HR".employees e
LEFT JOIN
    "HR".departments d on e.department_id = d.department_id
LEFT JOIN
    "HR".locations l on d.location_id = l.location_id
LEFT JOIN
    "HR".countries c on l.country_id = c.country_id
    -- Цепочка JOIN: сотрудник → отдел → локация → страна
GROUP BY
    d.department_name
HAVING
    count(DISTINCT c.country_id) > 3;
    -- HAVING фильтрует группы, где более 3 стран