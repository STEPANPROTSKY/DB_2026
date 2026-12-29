-- запускаем от владельца базы. учебные данные не нужны
-- assert прерывает проверку, если условие ложно
-- если ожидаем отказ, после вызова ставим assert false на случай, если запрет не сработал
-- в exception проверяем причину отказа. неожиданные ошибки не перехватываем
BEGIN;
SET LOCAL search_path = club, public;
SET LOCAL plpgsql.check_asserts = on;
SET LOCAL ROLE fitness_operator;

-- проверяем права, исправление карточек и ограничения справочников
DO $$
DECLARE
    visitor integer;
    same_visitor integer;
    coach integer;
BEGIN
    CALL add_client('Тест клиента', '+79990000901', NULL, NULL, visitor);
    CALL edit_client(visitor, 'Новое имя', '+79990000901', DATE '2000-02-01', 'test@example.org');
    CALL add_client('Тест клиента', '+79990000901', NULL, NULL, same_visitor);
    ASSERT same_visitor = visitor;
    ASSERT (SELECT registered_on = CURRENT_DATE AND email = 'test@example.org'
            AND birth_date = DATE '2000-02-01' FROM client WHERE id = visitor);

    BEGIN
        CALL edit_client(visitor, 'Тест клиента', '+79990000901', CURRENT_DATE + 1, NULL);
        ASSERT false;
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        DELETE FROM client WHERE id = visitor;
        ASSERT false;
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    CALL delete_client(visitor);

    CALL add_trainer('Тест тренера', '+79990000902', 'Пилатес', CURRENT_DATE, 'Тренер', coach);
    CALL edit_trainer(coach, 'Тест тренера', '+79990000902', 'Йога', CURRENT_DATE, 'Старший тренер');
    ASSERT (SELECT specialization = 'Йога' AND qualification = 'Старший тренер'
            FROM trainer WHERE id = coach);
    CALL delete_trainer(coach);
    RAISE NOTICE 'проверены права и карточки';
END;
$$;

-- берем первое число следующего месяца и первое число месяца после него
-- обе даты в будущем даже при запуске теста 31 декабря
DO $$
DECLARE
    day_a date := date_trunc('month', CURRENT_DATE) + INTERVAL '1 month';
    day_b date := day_a + INTERVAL '1 month';
    visitor integer;
    other_visitor integer;
    coach integer;
    unlimited_plan integer;
    guest_plan integer;
    package_plan integer;
    card integer;
    pass integer;
    pack integer;
    work_shift integer;
    first_lesson integer;
    second_lesson integer;
    next_month integer;
    last_lesson integer;
    unused integer;
BEGIN
    CALL add_client('Клиент А', '+79990000903', NULL, NULL, visitor);
    CALL add_client('Клиент Б', '+79990000904', NULL, NULL, other_visitor);
    CALL add_trainer('Тренер А', '+79990000905', 'Йога', CURRENT_DATE, 'Инструктор', coach);
    CALL add_plan('Проверка месяца', 'unlimited', 120, 3500, 1, unlimited_plan);
    CALL add_plan('Проверка гостя', 'guest', 1, 500, 1, guest_plan);
    CALL add_plan('Проверка пакета', 'package', 120, 900, 1, package_plan);
    CALL buy_membership(visitor, unlimited_plan, CURRENT_DATE, true, card);
    CALL buy_guest_visit(other_visitor, guest_plan, day_a, pass);
    CALL buy_membership(visitor, package_plan, CURRENT_DATE, false, pack);
    BEGIN
        CALL buy_membership(visitor, unlimited_plan, CURRENT_DATE - 1, false, unused);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'покупку нельзя оформить задним числом';
    END;

    CALL add_shift(coach, day_a + TIME '09:00', day_a + TIME '13:00', work_shift);
    ASSERT get_trainer_schedule_load(coach, day_a) = 0;
    ASSERT get_trainer_schedule_load(coach, day_a - 7) IS NULL;

    CALL add_workout(work_shift, 'Первая', day_a + TIME '09:00',
                     day_a + TIME '10:00', 'individual', 1, first_lesson);
    CALL add_workout(work_shift, 'Вторая', day_a + TIME '10:00',
                     day_a + TIME '10:30', 'group', 4, second_lesson);
    ASSERT get_trainer_schedule_load(coach, day_a) = 37.5;
    BEGIN
        CALL add_workout(work_shift, 'Пересечение', day_a + TIME '09:30',
                         day_a + TIME '10:30', 'group', 4, unused);
        ASSERT false;
    EXCEPTION WHEN exclusion_violation THEN NULL;
    END;
    BEGIN
        CALL add_workout(work_shift, 'Вне смены', day_a + TIME '08:30',
                         day_a + TIME '09:00', 'group', 4, unused);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'тренировка выходит за границы смены';
    END;

    CALL freeze_membership(card, day_a + 1);
    ASSERT (SELECT expires = day_a + 121 AND status = 'frozen' FROM cards WHERE id = card);
    BEGIN
        CALL book_workout(card, first_lesson);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'на дату занятия абонемент заморожен';
    END;
    CALL unfreeze_membership(card);
    ASSERT (SELECT expires = CURRENT_DATE + 120 FROM cards WHERE id = card);

    CALL book_workout(card, first_lesson);
    BEGIN
        CALL freeze_membership(card, day_a + 1);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'на дни заморозки есть записи';
    END;
    BEGIN
        CALL book_workout(pass, first_lesson);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'нет свободных мест';
    END;
    BEGIN
        CALL book_workout(card, second_lesson);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'исчерпан лимит посещений';
    END;

    -- отмена возвращает место гостю, но второй визит ему не положен
    CALL cancel_booking(card, first_lesson);
    CALL book_workout(pass, first_lesson);
    BEGIN
        CALL book_workout(pass, second_lesson);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'исчерпан лимит посещений';
    END;
    CALL cancel_booking(pass, first_lesson);
    CALL book_workout(card, first_lesson);
    CALL cancel_workout(first_lesson);
    ASSERT get_trainer_schedule_load(coach, day_a) = 12.5;

    -- по другому абонементу нельзя занять еще одно место на то же время
    CALL book_workout(card, second_lesson);
    BEGIN
        CALL book_workout(pack, second_lesson);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'у клиента уже есть занятие в это время';
    END;
    ASSERT (SELECT free_places = 3 FROM schedule WHERE id = second_lesson);
    ASSERT (SELECT COUNT(*) = 1 FROM get_client_visits(visitor, day_a));

    -- в следующем месяце у безлимита снова есть посещение, а у пакета лимит общий
    CALL add_shift(coach, day_b + TIME '09:00', day_b + TIME '13:00', work_shift);
    CALL add_workout(work_shift, 'Новый месяц', day_b + TIME '09:00',
                     day_b + TIME '10:00', 'group', 4, next_month);
    CALL book_workout(card, next_month);
    CALL cancel_booking(card, next_month);
    CALL cancel_booking(card, second_lesson);
    CALL book_workout(pack, second_lesson);
    BEGIN
        CALL book_workout(pack, next_month);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'исчерпан лимит посещений';
    END;

    -- в первый день без доступа запись отклоняется. после паузы эта дата доступна
    CALL add_shift(coach, CURRENT_DATE + 120 + TIME '09:00',
                   CURRENT_DATE + 120 + TIME '13:00', work_shift);
    CALL add_workout(work_shift, 'На границе срока', CURRENT_DATE + 120 + TIME '09:00',
                     CURRENT_DATE + 120 + TIME '10:00', 'group', 4, last_lesson);
    BEGIN
        CALL book_workout(card, last_lesson);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'занятие вне срока абонемента';
    END;
    CALL freeze_membership(card, CURRENT_DATE + 2);
    CALL book_workout(card, last_lesson);
    BEGIN
        CALL unfreeze_membership(card);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'после сокращения срока останутся записи за его пределами';
    END;
    ASSERT (SELECT status = 'frozen' FROM cards WHERE id = card);
    RAISE NOTICE 'проверены смены, загрузка, лимиты, отмены и заморозка';
END;
$$;

-- только для проверки прошедших занятий переходим к правам владельца
-- переносим даты тестовых строк в прошлое, чтобы не ждать окончания занятий
RESET ROLE;
DO $$
DECLARE
    visitor integer;
    coach integer;
    tariff integer;
    card integer;
    work_shift integer;
    first_lesson integer;
    second_lesson integer;
    third_lesson integer;
    bill integer;
    day_a date := CURRENT_DATE + 1;
BEGIN
    CALL add_client('Клиент В', '+79990000906', NULL, NULL, visitor);
    CALL add_trainer('Тренер В', '+79990000907', 'Бокс', CURRENT_DATE - 60, 'Тренер', coach);
    CALL add_plan('Проверка продления', 'unlimited', 30, 2500, 3, tariff);
    CALL buy_membership(visitor, tariff, CURRENT_DATE, true, card);
    CALL add_shift(coach, day_a + TIME '09:00', day_a + TIME '13:00', work_shift);

    -- три занятия подряд с тремя разными результатами
    CALL add_workout(work_shift, 'Бокс', day_a + TIME '09:00', day_a + TIME '10:00',
                     'group', 5, first_lesson);
    CALL add_workout(work_shift, 'Бокс', day_a + TIME '10:00', day_a + TIME '11:00',
                     'group', 5, second_lesson);
    CALL add_workout(work_shift, 'Бокс', day_a + TIME '11:00', day_a + TIME '12:00',
                     'group', 5, third_lesson);
    CALL book_workout(card, first_lesson);
    CALL book_workout(card, second_lesson);
    CALL book_workout(card, third_lesson);

    UPDATE client SET registered_on = CURRENT_DATE - 30 WHERE id = visitor;
    UPDATE membership SET starts = CURRENT_DATE - 30, expires = CURRENT_DATE WHERE id = card;
    UPDATE shift SET begins = begins - INTERVAL '2 days', ends = ends - INTERVAL '2 days'
    WHERE id = work_shift;
    UPDATE workout SET begins = begins - INTERVAL '2 days', ends = ends - INTERVAL '2 days'
    WHERE shift_id = work_shift;

    CALL mark_visit(card, first_lesson, 'attended');
    CALL mark_visit(card, second_lesson, 'excused');
    CALL mark_visit(card, third_lesson, 'missed');
    ASSERT (SELECT unexcused FROM get_client_visits(visitor, CURRENT_DATE - 1)
            WHERE workout_id = third_lesson);
    ASSERT (SELECT COUNT(*) = 3 AND COUNT(*) FILTER (WHERE unexcused) = 1
            FROM get_client_visits(visitor, CURRENT_DATE - 1));

    -- два запуска дадут один счет. into strict проверит, что он единственный
    CALL auto_renew_membership();
    CALL auto_renew_membership();
    SELECT id INTO STRICT bill FROM bills WHERE membership_id = card AND amount = 2500;

    -- отказ от продления аннулирует счет даже в последний день оплаты
    CALL set_auto_renew(card, false);
    ASSERT (SELECT status = 'void' FROM bills WHERE id = bill);

    -- возвращаем исходные условия примера и проверяем оплату нового счета на ту же дату
    UPDATE membership SET auto_renew = true WHERE id = card;
    CALL auto_renew_membership();
    SELECT id INTO STRICT bill FROM bills WHERE membership_id = card AND status = 'open';
    CALL pay_invoice(bill);
    ASSERT (SELECT expires = CURRENT_DATE + 30 FROM cards WHERE id = card);
    ASSERT (SELECT status = 'paid' FROM bills WHERE id = bill);
    BEGIN
        CALL pay_invoice(bill);
        ASSERT false;
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'счет недоступен для оплаты';
    END;
    RAISE NOTICE 'проверены посещаемость, выставление счета и оплата в последний день';
END;
$$;

ROLLBACK;
