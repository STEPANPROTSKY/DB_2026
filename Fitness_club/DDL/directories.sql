BEGIN;
SET LOCAL search_path = club, public;

-- процедуры вызываем через call. имена входных параметров начинаются с p_
-- returning передает номер новой строки в выходной параметр out
-- security definer позволяет выполнить команду от имени владельца процедуры
-- порядок поиска таблиц задан явно, чтобы случайно не обратиться к чужой таблице

-- при повторном обращении возвращаем номер существующей карточки по телефону
-- если дата рождения или почта неизвестны, передаем null
CREATE PROCEDURE add_client(
    p_name text, p_mobile text, p_birth_date date, p_email text, OUT client_id integer
)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    INSERT INTO client (full_name, mobile, birth_date, email)
    VALUES (p_name, p_mobile, p_birth_date, p_email)
    ON CONFLICT (mobile) DO NOTHING
    RETURNING id INTO client_id;

    -- если телефон занят, сохраняем прежние данные. для исправлений есть edit_client
    IF NOT FOUND THEN
        SELECT id INTO STRICT client_id FROM client WHERE mobile = p_mobile;
    END IF;
END;
$$;

-- исправляем карточку целиком, дата регистрации остается прежней
CREATE PROCEDURE edit_client(
    p_id integer, p_name text, p_mobile text, p_birth_date date, p_email text
)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    UPDATE client
    SET full_name = p_name, mobile = p_mobile, birth_date = p_birth_date, email = p_email
    WHERE id = p_id;

    -- found показывает, нашла ли предыдущая команда хотя бы одну строку
    IF NOT FOUND THEN
        RAISE EXCEPTION 'клиент не найден';
    END IF;
END;
$$;

-- внешний ключ из membership не даст удалить клиента с покупками
CREATE PROCEDURE delete_client(p_id integer)
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    DELETE FROM client WHERE id = p_id;
$$;

-- номер нового тренера понадобится при добавлении смен
CREATE PROCEDURE add_trainer(
    p_name text, p_mobile text, p_specialization text, p_hire_date date,
    p_qualification text, OUT trainer_id integer
)
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    INSERT INTO trainer (full_name, mobile, specialization, hire_date, qualification)
    VALUES (p_name, p_mobile, p_specialization, p_hire_date, p_qualification)
    RETURNING id;
$$;

-- при смене квалификации сохраняем номер тренера и связь с расписанием
CREATE PROCEDURE edit_trainer(
    p_id integer, p_name text, p_mobile text, p_specialization text,
    p_hire_date date, p_qualification text
)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    UPDATE trainer
    SET full_name = p_name, mobile = p_mobile, specialization = p_specialization,
        hire_date = p_hire_date, qualification = p_qualification
    WHERE id = p_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'тренер не найден';
    END IF;
END;
$$;

-- удалить можно только тренера без смен
CREATE PROCEDURE delete_trainer(p_id integer)
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    DELETE FROM trainer WHERE id = p_id;
$$;

-- при изменении цены или лимита заводим новый тариф
-- так условия уже проданных абонементов сохраняются
CREATE PROCEDURE add_plan(
    p_title text, p_kind plan_kind, p_days integer, p_price numeric,
    p_quota integer, OUT plan_id integer
)
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    INSERT INTO plan (title, kind, days, price, quota)
    VALUES (p_title, p_kind, p_days, p_price, p_quota)
    RETURNING id;
$$;

-- при опечатке можно исправить только название
CREATE PROCEDURE rename_plan(p_id integer, p_title text)
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    UPDATE plan SET title = p_title WHERE id = p_id;
$$;

-- удалить можно тариф, по которому еще никто не купил абонемент
CREATE PROCEDURE delete_plan(p_id integer)
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    DELETE FROM plan WHERE id = p_id;
$$;

COMMIT;
