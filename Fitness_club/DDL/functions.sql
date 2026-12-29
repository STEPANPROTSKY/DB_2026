BEGIN;
SET LOCAL search_path = club, public;

-- посещаемость по всем абонементам клиента за месяц выбранной даты
-- returns table задает имена и типы столбцов, которые вернет функция
CREATE FUNCTION get_client_visits(p_client integer, p_month date)
RETURNS TABLE (
    workout_id integer, title varchar, begins timestamp, result outcome, unexcused boolean
)
LANGUAGE sql STABLE
SET search_path = pg_catalog, club, pg_temp
AS $$
    SELECT
        s.id, s.title, s.begins, r.result,
        -- только подтвержденная неявка без причины дает true
        r.result = 'missed' AS unexcused
    FROM roster r
    JOIN schedule s ON s.id = r.workout_id
    WHERE r.client_id = p_client
      -- например, для любой даты декабря берем весь декабрь до 1 января
      AND s.begins >= date_trunc('month', p_month::timestamp)
      AND s.begins < date_trunc('month', p_month::timestamp) + INTERVAL '1 month'
    ORDER BY s.begins;
$$;

-- доля рабочего времени тренера, занятая тренировками за неделю
CREATE FUNCTION get_trainer_schedule_load(p_trainer integer, p_week date)
RETURNS numeric
LANGUAGE plpgsql STABLE
SET search_path = pg_catalog, club, pg_temp
AS $$
DECLARE
    monday date;
    available_seconds numeric;
    busy_seconds numeric;
BEGIN
    -- date_trunc с параметром week находит понедельник выбранной недели
    monday := date_trunc('week', p_week::timestamp)::date;

    -- смены считаем отдельно, иначе смена с двумя занятиями попадет в сумму дважды
    -- extract с параметром epoch переводит разницу между датами в секунды
    SELECT SUM(EXTRACT(EPOCH FROM ends - begins)) INTO available_seconds
    FROM shift
    WHERE trainer_id = p_trainer
      AND begins >= monday AND begins < monday + 7;

    -- без смен нет рабочего времени, по которому можно рассчитать процент
    IF available_seconds IS NULL THEN
        RETURN NULL;
    END IF;

    -- в расписании уже исключены отмененные занятия
    SELECT SUM(EXTRACT(EPOCH FROM ends - begins)) INTO busy_seconds
    FROM schedule
    WHERE trainer_id = p_trainer
      AND begins >= monday AND begins < monday + 7;

    -- если смены есть, но занятий нет, coalesce заменит пустую сумму нулем
    RETURN ROUND(100 * COALESCE(busy_seconds, 0) / available_seconds, 2);
END;
$$;

COMMIT;
