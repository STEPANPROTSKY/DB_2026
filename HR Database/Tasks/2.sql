-- Вывести только те комбинации «Отдел — Должность», где средняя зарплата превышает 8000
-- Решение: используем HAVING вместо WHERE для фильтрации по агрегатной функции (AVG)
SELECT
    d.department_name as "Отдел",
    j.job_title as "Должность",
    avg(e.salary) as "Средняя зарплата"
FROM
    "HR".employees e
LEFT JOIN
    "HR".departments d on e.department_id = d.department_id
LEFT JOIN
    "HR".jobs j on e.job_id = j.job_id
GROUP BY
    d.department_name, j.job_title
    -- GROUP BY обязателен при использовании агрегатных функций
HAVING
    avg(e.salary) > 8000
    -- HAVING - фильтруем результаты GROUP BY по условию (avg > 8000)
ORDER BY
    "Средняя зарплата" DESC;
    -- Сортируем по средней зарплате в убывающем порядке