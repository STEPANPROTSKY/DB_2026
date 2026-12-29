-- пример добавления, изменения и удаления карточки. запускаем файл целиком
BEGIN;
SET LOCAL ROLE fitness_operator;
SET LOCAL search_path = club, public;

-- в обычном запросе вместо выходной переменной передаем null
-- процедура вернет присвоенный номер клиента отдельной строкой
CALL add_client('Вера Романова', '+79000000042', NULL, NULL, NULL);
SELECT * FROM client WHERE mobile = '+79000000042';

-- находим номер по уникальному телефону. into strict ожидает ровно одну строку
DO $$
DECLARE
    client_number integer;
BEGIN
    SELECT id INTO STRICT client_number FROM client WHERE mobile = '+79000000042';
    CALL edit_client(client_number, 'Вера Петрова', '+79000000042',
                     DATE '1999-02-20', 'vera@example.org');
END;
$$;

-- фамилия изменилась, появились дата рождения и почта
SELECT * FROM client WHERE mobile = '+79000000042';

-- у клиента еще нет покупок, поэтому удаление разрешено
DO $$
DECLARE
    client_number integer;
BEGIN
    SELECT id INTO STRICT client_number FROM client WHERE mobile = '+79000000042';
    CALL delete_client(client_number);
END;
$$;

-- после удаления запрос вернет ноль строк
SELECT * FROM client WHERE mobile = '+79000000042';
ROLLBACK;
