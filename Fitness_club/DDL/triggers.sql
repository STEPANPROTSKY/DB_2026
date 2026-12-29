BEGIN;
SET LOCAL search_path = club, public;

-- в триггере old хранит строку до изменения, new после изменения
-- при смене срока или отказе от продления прежний открытый счет теряет силу
CREATE FUNCTION void_old_invoice() RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    UPDATE invoice SET status = 'void'
    WHERE membership_id = NEW.id AND status = 'open';
    RETURN NEW;
END;
$$;

CREATE TRIGGER invoice_after_change
AFTER UPDATE OF expires, auto_renew ON membership
FOR EACH ROW
WHEN (NEW.expires <> OLD.expires OR (OLD.auto_renew AND NOT NEW.auto_renew))
EXECUTE FUNCTION void_old_invoice();

-- обычный check видит только строку занятия. здесь нужны еще и границы смены
CREATE FUNCTION check_shift() RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM shift
        WHERE id = NEW.shift_id AND begins <= NEW.begins AND ends >= NEW.ends
    ) THEN
        RAISE EXCEPTION 'тренировка выходит за границы смены';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER workout_in_shift
BEFORE INSERT OR UPDATE OF shift_id, begins, ends ON workout
FOR EACH ROW EXECUTE FUNCTION check_shift();

-- проверяем заявку до сохранения. raise exception прерывает операцию
-- и сообщает сотруднику конкретную причину отказа
CREATE FUNCTION check_booking() RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, club, pg_temp
AS $$
DECLARE
    lesson workout%ROWTYPE;
    card membership%ROWTYPE;
    tariff plan%ROWTYPE;
    used_visits integer;
    occupied integer;
BEGIN
    -- блокировка занятия не дает двум клиентам одновременно занять последнее место
    SELECT * INTO lesson FROM workout WHERE id = NEW.workout_id FOR UPDATE;
    IF NOT FOUND OR lesson.cancelled OR lesson.begins <= LOCALTIMESTAMP THEN
        RAISE EXCEPTION 'занятие недоступно для записи';
    END IF;

    -- проверяем дату самой тренировки. записываться заранее можно
    SELECT * INTO card FROM membership WHERE id = NEW.membership_id FOR UPDATE;
    IF NOT FOUND OR lesson.begins < card.starts OR lesson.begins >= card.expires THEN
        RAISE EXCEPTION 'занятие вне срока абонемента';
    END IF;
    IF EXISTS (
        SELECT 1 FROM membership_freeze
        WHERE membership_id = card.id
          AND lesson.begins >= since AND lesson.begins < until_date
    ) THEN
        RAISE EXCEPTION 'на дату занятия абонемент заморожен';
    END IF;

    -- бронь, явка и неявка без причины расходуют посещение
    -- отмена и уважительный пропуск освобождают его
    SELECT * INTO tariff FROM plan WHERE id = card.plan_id;

    SELECT COUNT(*) INTO used_visits
    FROM booking b
    JOIN workout w ON w.id = b.workout_id
    WHERE b.membership_id = card.id
      AND b.result IN ('booked', 'attended', 'missed')
      AND (
          -- у пакета и гостя учитываем все занятия за срок покупки
          tariff.kind <> 'unlimited'
          -- для безлимита сравниваем первые числа месяцев с учетом года
          OR date_trunc('month', w.begins) = date_trunc('month', lesson.begins)
      );

    -- новая бронь пока не входит в число использованных посещений
    IF used_visits >= tariff.quota THEN
        RAISE EXCEPTION 'исчерпан лимит посещений';
    END IF;

    SELECT COUNT(*) INTO occupied
    FROM booking
    WHERE workout_id = lesson.id AND result <> 'cancelled';
    IF occupied >= lesson.capacity THEN
        RAISE EXCEPTION 'нет свободных мест';
    END IF;

    -- у клиента может быть несколько абонементов. блокируем его карточку,
    -- чтобы две заявки по разным покупкам проверялись по очереди
    PERFORM 1 FROM client WHERE id = card.client_id FOR UPDATE;
    IF EXISTS (
        SELECT 1
        FROM membership m
        JOIN booking b ON b.membership_id = m.id
        JOIN workout w ON w.id = b.workout_id
        WHERE m.client_id = card.client_id AND b.result <> 'cancelled'
          AND w.begins < lesson.ends AND w.ends > lesson.begins
    ) THEN
        RAISE EXCEPTION 'у клиента уже есть занятие в это время';
    END IF;

    RETURN NEW;
END;
$$;

-- before запускает проверку до записи каждой строки
-- при восстановлении брони проверяем лимит заново, при отметке о явке пропускаем
CREATE TRIGGER quota_check
BEFORE INSERT OR UPDATE OF result ON booking
FOR EACH ROW WHEN (NEW.result = 'booked')
EXECUTE FUNCTION check_booking();

COMMIT;
