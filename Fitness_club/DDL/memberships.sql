BEGIN;
SET LOCAL search_path = club, public;

-- регистрируем покупку после подтверждения оплаты
-- в отличие от простого запроса, здесь нужны переменные и проверка условий
CREATE PROCEDURE buy_membership(
    p_client integer, p_plan integer, p_start date, p_auto boolean, OUT card_id integer
)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
DECLARE
    -- %rowtype позволяет сохранить в переменной целую строку таблицы
    tariff plan%ROWTYPE;
BEGIN
    SELECT * INTO tariff FROM plan WHERE id = p_plan;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'тариф не найден';
    END IF;
    IF p_start < CURRENT_DATE THEN
        RAISE EXCEPTION 'покупку нельзя оформить задним числом';
    END IF;
    IF p_auto AND tariff.kind <> 'unlimited' THEN
        RAISE EXCEPTION 'автопродление доступно только для безлимита';
    END IF;

    -- прибавление целого числа к дате сдвигает ее на столько же дней
    INSERT INTO membership (client_id, plan_id, starts, expires, auto_renew)
    VALUES (p_client, p_plan, p_start, p_start + tariff.days, p_auto)
    RETURNING id INTO card_id;
END;
$$;

-- гостевой визит оформляем на зарегистрированного клиента
-- срок в один день и одно посещение уже проверены в таблице plan
CREATE PROCEDURE buy_guest_visit(
    p_client integer, p_plan integer, p_day date, OUT card_id integer
)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM plan WHERE id = p_plan AND kind = 'guest') THEN
        RAISE EXCEPTION 'для разового визита нужен гостевой тариф';
    END IF;

    CALL buy_membership(p_client, p_plan, p_day, false, card_id);
END;
$$;

-- пауза начинается сегодня. в день возврата уже можно заниматься
CREATE PROCEDURE freeze_membership(p_card integer, p_return date)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
DECLARE
    card membership%ROWTYPE;
BEGIN
    -- for update блокирует строку до конца транзакции
    -- так при одновременной записи на занятие проверяется уже новый срок
    SELECT * INTO card FROM membership WHERE id = p_card FOR UPDATE;
    IF NOT FOUND OR CURRENT_DATE < card.starts OR CURRENT_DATE >= card.expires THEN
        RAISE EXCEPTION 'нужен действующий абонемент';
    END IF;
    IF p_return IS NULL OR p_return <= CURRENT_DATE THEN
        RAISE EXCEPTION 'дата возврата должна быть позже сегодняшней';
    END IF;
    IF EXISTS (SELECT 1 FROM plan WHERE id = card.plan_id AND kind = 'guest') THEN
        RAISE EXCEPTION 'гостевой визит нельзя заморозить';
    END IF;
    IF EXISTS (
        SELECT 1 FROM membership_freeze
        WHERE membership_id = p_card AND since <= CURRENT_DATE AND until_date > CURRENT_DATE
    ) THEN
        RAISE EXCEPTION 'абонемент уже заморожен';
    END IF;

    -- exists достаточно найти одну запись, которая попадает в паузу
    IF EXISTS (
        SELECT 1
        FROM booking b
        JOIN workout w ON w.id = b.workout_id
        WHERE b.membership_id = p_card AND b.result <> 'cancelled'
          AND w.begins >= CURRENT_DATE AND w.begins < p_return
    ) THEN
        RAISE EXCEPTION 'на дни заморозки есть записи';
    END IF;

    INSERT INTO membership_freeze (membership_id, since, until_date)
    VALUES (p_card, CURRENT_DATE, p_return);

    -- с 10 до 13 июня пропускаем три дня, их и прибавляем к сроку
    UPDATE membership
    SET expires = expires + (p_return - CURRENT_DATE)
    WHERE id = p_card;
END;
$$;

-- при возврате по плану процедура не нужна, проверка даты сама разрешит запись
CREATE PROCEDURE unfreeze_membership(p_card integer)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
DECLARE
    pause membership_freeze%ROWTYPE;
    new_end date;
BEGIN
    SELECT expires INTO new_end FROM membership WHERE id = p_card FOR UPDATE;

    SELECT * INTO pause
    FROM membership_freeze
    WHERE membership_id = p_card
      AND since <= CURRENT_DATE AND until_date > CURRENT_DATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'у абонемента нет действующей заморозки';
    END IF;

    -- вычитаем только те дни, которые клиент еще не использовал
    new_end := new_end - (pause.until_date - CURRENT_DATE);
    IF EXISTS (
        SELECT 1
        FROM booking b
        JOIN workout w ON w.id = b.workout_id
        WHERE b.membership_id = p_card AND b.result <> 'cancelled'
          AND w.begins >= new_end
    ) THEN
        RAISE EXCEPTION 'после сокращения срока останутся записи за его пределами';
    END IF;

    -- при возврате в тот же день фактическая длительность паузы равна нулю
    IF pause.since = CURRENT_DATE THEN
        DELETE FROM membership_freeze
        WHERE membership_id = p_card AND since = pause.since;
    ELSE
        UPDATE membership_freeze
        SET until_date = CURRENT_DATE
        WHERE membership_id = p_card AND since = pause.since;
    END IF;

    UPDATE membership SET expires = new_end WHERE id = p_card;
END;
$$;

COMMIT;
