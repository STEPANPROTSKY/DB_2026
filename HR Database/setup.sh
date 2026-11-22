#!/bin/bash

# Очистить старый контейнер и volume если существуют
echo "Очистка старых данных..."
docker-compose down -v 2>/dev/null || true
sleep 2

# Поднять docker контейнер
echo "Запуск PostgreSQL контейнера..."
docker-compose up -d

# Подождать пока контейнер запустится
echo "Ожидание запуска базы данных..."
sleep 5

# Накатить DDL схему
echo "Создание схемы базы данных..."
docker exec -i hr_database psql -U postgres -d postgres < DDL.sql

# Загрузить DML данные
echo "Загрузка данных..."
docker exec -i hr_database psql -U postgres -d postgres < DML/regions_202611191915.sql
docker exec -i hr_database psql -U postgres -d postgres < DML/countries_202611191913.sql
docker exec -i hr_database psql -U postgres -d postgres < DML/locations_202611191914.sql
docker exec -i hr_database psql -U postgres -d postgres < DML/jobs_202611191914.sql

# Временно отключаем constraint checks для загрузки взаимосвязанных данных
echo "Загрузка departments и employees..."
docker exec -i hr_database psql -U postgres -d postgres << 'EOSQL'
ALTER TABLE "HR".employees DISABLE TRIGGER ALL;
ALTER TABLE "HR".departments DISABLE TRIGGER ALL;
ALTER TABLE "HR".job_history DISABLE TRIGGER ALL;
EOSQL

docker exec -i hr_database psql -U postgres -d postgres < DML/departments_202611191913.sql
docker exec -i hr_database psql -U postgres -d postgres < DML/employees_202611191914.sql

docker exec -i hr_database psql -U postgres -d postgres << 'EOSQL'
ALTER TABLE "HR".employees ENABLE TRIGGER ALL;
ALTER TABLE "HR".departments ENABLE TRIGGER ALL;
ALTER TABLE "HR".job_history ENABLE TRIGGER ALL;
EOSQL

docker exec -i hr_database psql -U postgres -d postgres < DML/job_history_202611191914.sql

echo "✓ База данных готова к работе!"
echo "Подключение: psql -h localhost -U postgres"
