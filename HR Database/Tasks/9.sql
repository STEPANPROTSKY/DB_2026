-- Посчитать, сколько раз сотрудники в среднем меняют должность (отношение записей в job_history к количеству сотрудников).
-- Решение: (количество записей в job_history) / (количество уникальных сотрудников)
SELECT
    CAST(COUNT(*) AS FLOAT) / (SELECT COUNT(DISTINCT employee_id) FROM "HR".employees) as "Среднее количество смен должности"
    -- CAST(...AS FLOAT) - преобразуем в число с дробной частью для точного расчета
    -- COUNT(*) - считаем все записи в job_history (каждая запись = смена должности)
    -- COUNT(DISTINCT employee_id) FROM employees - количество всех сотрудников
FROM
    "HR".job_history;