# HR Database - Учебный проект для отработки запросов

База данных для управления персоналом с отделами, сотрудниками, должностями и историей работы.

## Быстрый старт

### Запуск базы данных

```bash
# Автоматическая установка (рекомендуется)
./setup.sh

# Или вручную
docker-compose up -d
```

### Подключение к базе

```bash
# Через docker
docker exec -it hr_database psql -U postgres

# Локально (если установлен psql)
psql -h localhost -U postgres -p 5432
```

**Учетные данные:**
- Пользователь: `postgres`
- Пароль: `postgres`
- База данных: `postgres`
- Схема: `HR`

## Структура базы данных

```
HR (схема)
├── regions (регионы)
├── countries (страны)
├── locations (локации/офисы)
├── departments (отделы)
├── jobs (должности)
├── employees (сотрудники)
└── job_history (история работы)
```

## Задания (Tasks/)

Все SQL запросы находятся в папке `Tasks/`:

1. **1.sql** - Статистика по отделам и должностям
2. **2.sql** - Комбинации с зарплатой > 8000
3. **3.sql** - Наем по месяцам
4. **4.sql** - Отделы с сотрудниками из 3+ стран
5. **5.sql** - Зарплата по городам (>=2 чел.)
6. **6.sql** - Отделы без сотрудников
7. **7.sql** - Сотрудники и локации (FULL JOIN)
8. **8.sql** - Отдел сотрудника и начальника
9. **9.sql** - Среднее кол-во смен должности
10. **10.sql** - Количество отделов на сотрудника
11. **11.sql** - Макс. зарплата по городам
12. **12.sql** - Возврат на должность дважды

### Запуск запросов

```bash
# Запустить конкретный запрос
docker exec -i hr_database psql -U postgres < Tasks/1.sql

# Или через docker exec
docker exec hr_database psql -U postgres -f /Tasks/1.sql
```

## Команды

```bash
# Остановить базу
docker-compose down

# Полная очистка (с удалением данных)
docker-compose down -v

# Перезапуск
docker-compose restart

# Просмотр логов
docker-compose logs -f
```

## Структура проекта

```
.
├── DDL.sql                  # Схема базы данных
├── DML/                     # Данные для загрузки
│   ├── regions_*.sql
│   ├── countries_*.sql
│   ├── locations_*.sql
│   ├── jobs_*.sql
│   ├── departments_*.sql
│   ├── employees_*.sql
│   └── job_history_*.sql
├── Tasks/                   # SQL запросы (задания)
│   ├── 1.sql
│   ├── 2.sql
│   └── ...
├── docker-compose.yml       # Конфигурация Docker
├── setup.sh                 # Скрипт автоматической установки
└── README.md               # Этот файл
```
