BEGIN;

-- все таблицы клуба храним в отдельной схеме
-- set local позволяет до конца этой транзакции писать client вместо club.client
CREATE SCHEMA club;
SET LOCAL search_path = club, public;

-- расширение позволяет в одном ограничении сравнить номер тренера и время смены
CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;

-- перечисления задают допустимые значения полей из физической модели
CREATE TYPE plan_kind AS ENUM ('unlimited', 'package', 'guest');
CREATE TYPE invoice_status AS ENUM ('open', 'paid', 'void');
CREATE TYPE workout_format AS ENUM ('group', 'individual');
CREATE TYPE outcome AS ENUM ('booked', 'attended', 'excused', 'missed', 'cancelled');

-- у каждой таблицы со своим номером есть отдельная последовательность
-- nextval выдает следующий номер, даже если предыдущую операцию отменили
CREATE SEQUENCE client_seq AS integer;
CREATE SEQUENCE trainer_seq AS integer;
CREATE SEQUENCE plan_seq AS integer;
CREATE SEQUENCE membership_seq AS integer;
CREATE SEQUENCE invoice_seq AS integer;
CREATE SEQUENCE shift_seq AS integer;
CREATE SEQUENCE workout_seq AS integer;

-- клиента ищем по телефону, так как у разных людей могут совпадать имена
-- телефон записываем со знаком плюс и кодом страны, без пробелов и скобок
CREATE TABLE client (
    id integer PRIMARY KEY DEFAULT nextval('client_seq'),
    full_name varchar(150) NOT NULL CHECK (trim(full_name) <> ''),
    mobile varchar(20) NOT NULL UNIQUE CHECK (mobile ~ '^[+][1-9][0-9]{7,14}$'),
    birth_date date,
    email varchar(254),
    registered_on date NOT NULL DEFAULT CURRENT_DATE,
    CHECK (birth_date <= registered_on AND registered_on <= CURRENT_DATE),
    -- простая проверка на наличие имени, знака @ и домена с точкой
    CHECK (email ~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$')
);

-- в карточке тренера все поля обязательны
CREATE TABLE trainer (
    id integer PRIMARY KEY DEFAULT nextval('trainer_seq'),
    full_name varchar(150) NOT NULL CHECK (trim(full_name) <> ''),
    mobile varchar(20) NOT NULL UNIQUE CHECK (mobile ~ '^[+][1-9][0-9]{7,14}$'),
    specialization varchar(120) NOT NULL CHECK (trim(specialization) <> ''),
    hire_date date NOT NULL CHECK (hire_date <= CURRENT_DATE),
    qualification varchar(150) NOT NULL CHECK (trim(qualification) <> '')
);

-- для безлимита quota задает порог за месяц, для пакета за весь срок
-- гостю доступно одно занятие в выбранный день
CREATE TABLE plan (
    id integer PRIMARY KEY DEFAULT nextval('plan_seq'),
    title varchar(150) NOT NULL UNIQUE CHECK (trim(title) <> ''),
    kind plan_kind NOT NULL,
    days smallint NOT NULL CHECK (days BETWEEN 1 AND 3660),
    price numeric(12,2) NOT NULL CHECK (price > 0 AND price <> 'NaN'),
    quota integer NOT NULL CHECK (quota > 0),
    CHECK (kind <> 'guest' OR (days = 1 AND quota = 1))
);

-- одна строка соответствует одной покупке по выбранному тарифу
-- starts входит в срок, expires обозначает первый день без доступа
CREATE TABLE membership (
    id integer PRIMARY KEY DEFAULT nextval('membership_seq'),
    client_id integer NOT NULL REFERENCES client(id),
    plan_id integer NOT NULL REFERENCES plan(id),
    starts date NOT NULL,
    expires date NOT NULL,
    auto_renew boolean NOT NULL DEFAULT false,
    CHECK (expires > starts)
);

-- для одной покупки сохраняем все периоды заморозки
-- exclude запрещает пересечение дат (&&) только у одного и того же абонемента (=)
-- диапазон [) включает начало паузы и исключает день возврата
CREATE TABLE membership_freeze (
    membership_id integer REFERENCES membership(id),
    since date,
    until_date date NOT NULL,
    PRIMARY KEY (membership_id, since),
    CHECK (until_date > since),
    EXCLUDE USING gist (membership_id WITH =, daterange(since, until_date, '[)') WITH &&)
);

-- цену фиксируем при выставлении счета, оплатить можно и в день due_date
CREATE TABLE invoice (
    id integer PRIMARY KEY DEFAULT nextval('invoice_seq'),
    membership_id integer NOT NULL REFERENCES membership(id),
    issued date NOT NULL DEFAULT CURRENT_DATE,
    due_date date NOT NULL CHECK (due_date >= issued),
    amount numeric(12,2) NOT NULL CHECK (amount > 0 AND amount <> 'NaN'),
    status invoice_status NOT NULL DEFAULT 'open'
);

-- после отмены заморозки срок может вернуться к прежней дате
-- аннулированный счет не должен мешать выставить новый на эту дату
CREATE UNIQUE INDEX one_invoice_per_date ON invoice (membership_id, due_date)
WHERE status <> 'void';

-- перерыв между двумя сменами не входит в доступное время тренера
-- приведение к date оставляет только дату, так проверяем границы одного дня
CREATE TABLE shift (
    id integer PRIMARY KEY DEFAULT nextval('shift_seq'),
    trainer_id integer NOT NULL REFERENCES trainer(id),
    begins timestamp(0) NOT NULL,
    ends timestamp(0) NOT NULL,
    CHECK (begins < ends AND begins::date = ends::date),
    EXCLUDE USING gist (trainer_id WITH =, tsrange(begins, ends, '[)') WITH &&)
);

-- тренера определяем по смене. отмененное занятие освобождает время
-- если одно занятие заканчивается в 11, следующее можно начать ровно в 11
CREATE TABLE workout (
    id integer PRIMARY KEY DEFAULT nextval('workout_seq'),
    shift_id integer NOT NULL REFERENCES shift(id),
    title varchar(150) NOT NULL CHECK (trim(title) <> ''),
    begins timestamp(0) NOT NULL,
    ends timestamp(0) NOT NULL,
    format workout_format NOT NULL,
    capacity integer NOT NULL CHECK (capacity > 0),
    cancelled boolean NOT NULL DEFAULT false,
    CHECK (begins < ends),
    CHECK (format <> 'individual' OR capacity = 1),
    EXCLUDE USING gist (shift_id WITH =, tsrange(begins, ends, '[)') WITH &&)
        WHERE (NOT cancelled)
);

-- одну пару абонемента и тренировки храним один раз
-- при отмене, повторной записи и отметке о явке меняем только result
CREATE TABLE booking (
    membership_id integer REFERENCES membership(id),
    workout_id integer REFERENCES workout(id),
    result outcome NOT NULL DEFAULT 'booked',
    PRIMARY KEY (membership_id, workout_id)
);

-- owned by связывает последовательность с полем, чтобы при удалении таблицы
-- ее последовательность тоже удалялась
ALTER SEQUENCE client_seq OWNED BY client.id;
ALTER SEQUENCE trainer_seq OWNED BY trainer.id;
ALTER SEQUENCE plan_seq OWNED BY plan.id;
ALTER SEQUENCE membership_seq OWNED BY membership.id;
ALTER SEQUENCE invoice_seq OWNED BY invoice.id;
ALTER SEQUENCE shift_seq OWNED BY shift.id;
ALTER SEQUENCE workout_seq OWNED BY workout.id;

-- по этим полям часто ищем покупки клиента, участников занятия и сроки продления
CREATE INDEX membership_client ON membership (client_id);
CREATE INDEX booking_workout ON booking (workout_id);
CREATE INDEX renewal_dates ON membership (expires) WHERE auto_renew;

COMMIT;
