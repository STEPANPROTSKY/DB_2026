-- Посчитать количество сотрудников, минимальную и максимальную зарплату в разрезе «Отдел — Должность».
-- Решение: объединяем таблицы для получения названий вместо ID
SELECT  
    d.department_name as "Отдел",
    j.job_title as "Должность",
    count(e.employee_id) as "Кол-во сотрудников",
    min(e.salary) as "мин. зарплата",
    max(e.salary) as "макс. зарплата"
FROM
    "HR".employees e
LEFT JOIN
    "HR".departments d on e.department_id = d.department_id
    -- LEFT JOIN показывает сотрудников даже если отдел не найден
LEFT JOIN
    "HR".jobs j on e.job_id = j.job_id
    -- LEFT JOIN показывает сотрудников даже если должность не найдена
GROUP BY
    d.department_name, j.job_title
    -- Группируем по названиям для удобства чтения результатов
ORDER BY
    d.department_name, j.job_title
    -- Сортируем для читаемости результатов