BEGIN;
SET LOCAL search_path = club, public;

-- клиент может изменить решение об автопродлении уже после покупки
-- при отключении триггер из triggers.sql аннулирует открытый счет
CREATE PROCEDURE set_auto_renew(p_card integer, p_enabled boolean)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
BEGIN
    UPDATE membership m
    SET auto_renew = p_enabled
    FROM plan p
    WHERE m.id = p_card AND m.plan_id = p.id
      AND p.kind = 'unlimited'
      -- в последний день оплаты клиент еще может отказаться от открытого счета
      AND (m.expires > CURRENT_DATE OR (NOT p_enabled AND m.expires = CURRENT_DATE));

    IF NOT FOUND THEN
        RAISE EXCEPTION 'нужен безлимитный абонемент с неистекшим сроком';
    END IF;
END;
$$;

-- первого числа собираем счета на весь месяц. при следующих запусках
-- учитываем новые покупки и изменения срока после заморозки
CREATE PROCEDURE auto_renew_membership()
LANGUAGE sql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
    -- каждая строка выборки становится отдельным счетом
    INSERT INTO invoice (membership_id, due_date, amount)
    SELECT m.id, m.expires, p.price
    FROM membership m
    JOIN plan p ON p.id = m.plan_id
    WHERE m.auto_renew AND p.kind = 'unlimited'
      AND m.expires >= CURRENT_DATE
      AND m.expires < date_trunc('month', CURRENT_DATE) + INTERVAL '1 month'
    ORDER BY m.id
    FOR UPDATE OF m
    -- уникальный индекс исключает второй счет на ту же дату
    ON CONFLICT (membership_id, due_date) WHERE status <> 'void' DO NOTHING;
$$;

-- продлеваем абонемент только после подтверждения оплаты
CREATE PROCEDURE pay_invoice(p_invoice integer)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, club, pg_temp
AS $$
DECLARE
    card membership%ROWTYPE;
BEGIN
    -- сначала блокируем абонемент, как и при изменении его срока
    SELECT m.* INTO card
    FROM membership m
    JOIN invoice i ON i.membership_id = m.id
    WHERE i.id = p_invoice
    FOR UPDATE OF m;

    -- в день платежа счет еще действителен. повторно оплатить его нельзя
    UPDATE invoice SET status = 'paid'
    WHERE id = p_invoice AND status = 'open'
      AND due_date = card.expires AND due_date >= CURRENT_DATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'счет недоступен для оплаты';
    END IF;

    -- прибавляем дни к прежней границе срока, чтобы сохранить оплаченные дни
    UPDATE membership m
    SET expires = m.expires + p.days
    FROM plan p
    WHERE m.id = card.id AND p.id = m.plan_id;
END;
$$;

COMMIT;
