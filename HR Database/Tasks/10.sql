-- Для каждого сотрудника вывести количество отделов, в которых он успел поработать (включая текущий).
-- Решение: LEFT JOIN с job_history + COALESCE + COUNT(DISTINCT) для подсчета уникальных отделов
SELECT
    e.first_name as "Имя",
    e.last_name as "Фамилия",
    e.employee_id as "ID сотрудника",
    COUNT(DISTINCT COALESCE(jh.department_id, d.department_id)) as "Количество отделов"
    -- COALESCE(jh.department_id, d.department_id) - берет department_id из job_history, если есть, иначе из текущего отдела
    -- COUNT(DISTINCT ...) - считает уникальные отделы (если один отдел встречается несколько раз, считает один раз)
FROM
    "HR".employees e
LEFT JOIN
    "HR".departments d on e.department_id = d.department_id
    -- d = текущий отдел сотрудника
LEFT JOIN
    "HR".job_history jh on e.employee_id = jh.employee_id
    -- jh = все предыдущие отделы из истории
GROUP BY
    e.employee_id, e.first_name, e.last_name
    -- GROUP BY обязателен при использовании COUNT с DISTINCT
ORDER BY
    e.last_name;