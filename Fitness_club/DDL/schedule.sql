BEGIN;
SET LOCAL search_path = club, public;

-- сначала создаем смену и получаем ее номер
CREATE PROCEDURE add_shift(
    p_trainer integer, p_start timestamp, p_end timestamp, OUT shift_id integer
)
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    INSERT INTO shift (trainer_id, begins, ends)
    VALUES (p_trainer, p_start, p_end)
    RETURNING id;
$$;

-- смену с занятиями защищает внешний ключ из workout
CREATE PROCEDURE delete_shift(p_shift integer)
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    DELETE FROM shift WHERE id = p_shift;
$$;

-- время сверяет со сменой триггер, пересечения проверяет ограничение таблицы
CREATE PROCEDURE add_workout(
    p_shift integer, p_title text, p_start timestamp, p_end timestamp,
    p_format workout_format, p_capacity integer, OUT workout_id integer
)
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    INSERT INTO workout (shift_id, title, begins, ends, format, capacity)
    VALUES (p_shift, p_title, p_start, p_end, p_format, p_capacity)
    RETURNING id;
$$;

-- при переносе отменяем старое занятие и отдельно создаем новое
CREATE PROCEDURE cancel_workout(p_workout integer)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    UPDATE workout SET cancelled = true
    WHERE id = p_workout AND NOT cancelled AND begins > LOCALTIMESTAMP;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'отменить можно только предстоящее занятие';
    END IF;

    -- возвращаем посещение сразу всем участникам
    UPDATE booking SET result = 'cancelled'
    WHERE workout_id = p_workout AND result = 'booked';
END;
$$;

-- триггер из triggers.sql проверяет и первую, и повторную запись
CREATE PROCEDURE book_workout(p_card integer, p_workout integer)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    -- сначала блокируем занятие, затем меняем запись в том же порядке, что при отмене
    -- perform выполняет запрос без сохранения результата
    PERFORM 1 FROM workout WHERE id = p_workout FOR UPDATE;

    UPDATE booking SET result = 'booked'
    WHERE membership_id = p_card AND workout_id = p_workout AND result = 'cancelled';

    -- если отмененной записи нет, создаем новую со статусом booked
    IF NOT FOUND THEN
        INSERT INTO booking (membership_id, workout_id) VALUES (p_card, p_workout);
    END IF;
END;
$$;

-- отмена одной брони до начала тренировки освобождает место и посещение
CREATE PROCEDURE cancel_booking(p_card integer, p_workout integer)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    PERFORM 1 FROM workout WHERE id = p_workout AND begins > LOCALTIMESTAMP FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'для отмены выберите предстоящее занятие';
    END IF;

    UPDATE booking SET result = 'cancelled'
    WHERE membership_id = p_card AND workout_id = p_workout AND result = 'booked';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'активная запись не найдена';
    END IF;
END;
$$;

-- после окончания занятия тренер указывает явку, уважительный пропуск
-- или неявку без уважительной причины. до отметки сохраняется бронь
CREATE PROCEDURE mark_visit(p_card integer, p_workout integer, p_result outcome)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    UPDATE booking b
    SET result = p_result
    FROM workout w
    WHERE b.workout_id = w.id AND w.id = p_workout
      AND b.membership_id = p_card AND b.result = 'booked'
      AND w.ends <= LOCALTIMESTAMP AND NOT w.cancelled
      AND p_result IN ('attended', 'excused', 'missed');

    IF NOT FOUND THEN
        RAISE EXCEPTION 'проверьте бронь, результат и время окончания занятия';
    END IF;
END;
$$;

COMMIT;
