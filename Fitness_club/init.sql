-- psql ищет файлы относительно этого скрипта и останавливается при первой ошибке
\set ON_ERROR_STOP on
\ir DDL/tables.sql
\ir DDL/directories.sql
\ir DDL/memberships.sql
\ir DDL/invoices.sql
\ir DDL/schedule.sql
\ir DDL/triggers.sql
\ir DDL/views.sql
\ir DDL/functions.sql
\ir DDL/permissions.sql
