-- запускаем один раз после ddl. если один из вызовов завершится ошибкой,
-- вся загрузка отменится и в базе не останется половины примера
BEGIN;
SET LOCAL ROLE fitness_operator;
SET LOCAL search_path = club, public;

-- do выполняет блок один раз. в declare сохраняем номера, которые вернут процедуры
-- так пример работает и тогда, когда первый номер последовательности уже занят
DO $$
DECLARE
    elena integer;
    maxim integer;
    anna integer;
    ivan integer;
    maria integer;
    oleg integer;
    irina integer;
    anton integer;
    monthly integer;
    package_plan integer;
    guest integer;
    day_plan integer;
    elena_card integer;
    maxim_card integer;
    anna_card integer;
    ivan_card integer;
    extra_card integer;
    morning integer;
    evening integer;
    pilates integer;
    personal integer;
    stretching integer;
    lesson_day date := CURRENT_DATE + 1;
BEGIN
    -- у двух клиентов заполнены только обязательные поля
    CALL add_client('Елена Ильина', '+79001112233', DATE '1998-04-12', 'elena@example.org', elena);
    CALL add_client('Максим Орлов', '+79001112234', DATE '2001-08-23', NULL, maxim);
    CALL add_client('Анна Волкова', '+79001112235', NULL, NULL, anna);
    CALL add_client('Иван Соколов', '+79001112236', NULL, 'ivan@example.org', ivan);
    CALL add_client('Мария Зайцева', '+79001112237', NULL, NULL, maria);

    -- для сравнения загрузки у тренеров разное число смен и занятий
    CALL add_trainer('Олег Миронов', '+79004445566', 'Пилатес', DATE '2022-09-01',
                     'Инструктор групповых программ', oleg);
    CALL add_trainer('Ирина Котова', '+79004445567', 'Йога', DATE '2023-02-01',
                     'Старший тренер', irina);
    CALL add_trainer('Антон Лапин', '+79004445568', 'Бокс', DATE '2024-05-10',
                     'Мастер спорта', anton);

    -- после названия и вида указываем срок в днях, цену в рублях и лимит
    CALL add_plan('Клубный 30', 'unlimited', 30, 3200, 20, monthly);
    CALL add_plan('Пакет на 8 занятий', 'package', 60, 2400, 8, package_plan);
    CALL add_plan('Гостевой визит', 'guest', 1, 500, 1, guest);
    CALL add_plan('Дневной безлимит', 'unlimited', 1, 750, 4, day_plan);

    -- у елены две покупки, у марии пока есть только карточка клиента
    CALL buy_membership(elena, monthly, CURRENT_DATE, true, elena_card);
    CALL buy_membership(elena, package_plan, lesson_day, false, extra_card);
    CALL buy_guest_visit(maxim, guest, lesson_day, maxim_card);
    CALL buy_membership(anna, package_plan, CURRENT_DATE, false, anna_card);
    CALL buy_membership(ivan, day_plan, CURRENT_DATE, false, ivan_card);

    -- заморозка добавит к сроку пакета три дня
    CALL freeze_membership(anna_card, CURRENT_DATE + 3);

    -- счет появится, если срок заканчивается в этом месяце
    -- в последний день месяца завтрашний платеж попадет в следующий запуск
    CALL set_auto_renew(ivan_card, true);
    CALL auto_renew_membership();

    -- дата плюс время дают точное начало и конец завтрашней смены
    CALL add_shift(oleg, lesson_day + TIME '09:00', lesson_day + TIME '13:00', morning);
    CALL add_shift(irina, lesson_day + TIME '16:00', lesson_day + TIME '20:00', evening);

    CALL add_workout(morning, 'Пилатес', lesson_day + TIME '10:00',
                     lesson_day + TIME '11:00', 'group', 8, pilates);
    CALL add_workout(morning, 'Персональная', lesson_day + TIME '11:00',
                     lesson_day + TIME '11:30', 'individual', 1, personal);
    CALL add_workout(evening, 'Растяжка', lesson_day + TIME '17:00',
                     lesson_day + TIME '18:00', 'group', 6, stretching);

    -- двое в группе. гость использует свой единственный визит
    CALL book_workout(elena_card, pilates);
    CALL book_workout(maxim_card, pilates);

    -- клиент отменяет одну запись, а клуб отменяет другое занятие целиком
    -- в итоге персональная тренировка свободна, а растяжка исчезнет из расписания
    CALL book_workout(extra_card, personal);
    CALL cancel_booking(extra_card, personal);
    CALL book_workout(extra_card, stretching);
    CALL cancel_workout(stretching);
END;
$$;

COMMIT;
