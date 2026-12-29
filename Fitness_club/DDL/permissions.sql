BEGIN;
SET LOCAL search_path = club, public;

-- роль оператора общая для сотрудников учебного клуба
-- роли действуют на весь сервер, поэтому при установке во вторую базу проверяем имя
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'fitness_operator') THEN
        CREATE ROLE fitness_operator NOLOGIN;
    END IF;
END;
$$;

-- оператор читает справочники и представления, а данные меняет через call
GRANT USAGE ON SCHEMA club TO fitness_operator;
GRANT SELECT ON client, trainer, plan, shift, cards, roster, schedule, bills TO fitness_operator;

-- убираем общее право на вызов и разрешаем оператору процедуры и два отчета
REVOKE EXECUTE ON ALL ROUTINES IN SCHEMA club FROM PUBLIC;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA club TO fitness_operator;
GRANT EXECUTE ON FUNCTION get_client_visits(integer, date),
                          get_trainer_schedule_load(integer, date) TO fitness_operator;

COMMIT;
