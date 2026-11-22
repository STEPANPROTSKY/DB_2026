-- DROP SCHEMA "HR";

CREATE SCHEMA "HR" AUTHORIZATION postgres;

-- DROP SEQUENCE "HR".employees_seq;

CREATE SEQUENCE "HR".employees_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 9999
	START 500
	CACHE 1
	NO CYCLE;-- "HR".employees2 definition

-- Drop table

-- DROP TABLE "HR".employees2;

CREATE TABLE "HR".employees2 (
	employee_id int4 NULL,
	first_name varchar(20) NULL,
	last_name varchar(25) NULL,
	email varchar(25) NULL,
	phone_number varchar(20) NULL,
	hire_date date NULL,
	job_id varchar(10) NULL,
	salary numeric(8, 2) NULL,
	commission_pct numeric(2, 2) NULL,
	manager_id int4 NULL,
	department_id int4 NULL
);


-- "HR".jobs definition

-- Drop table

-- DROP TABLE "HR".jobs;

CREATE TABLE "HR".jobs (
	job_id varchar(10) NOT NULL,
	job_title varchar(35) NOT NULL,
	min_salary numeric(6) NULL,
	max_salary numeric(6) NULL,
	CONSTRAINT jobs_pkey PRIMARY KEY (job_id)
);


-- "HR".regions definition

-- Drop table

-- DROP TABLE "HR".regions;

CREATE TABLE "HR".regions (
	region_id int4 NOT NULL,
	region_name varchar(25) NULL,
	CONSTRAINT regions_pkey PRIMARY KEY (region_id)
);


-- "HR".countries definition

-- Drop table

-- DROP TABLE "HR".countries;

CREATE TABLE "HR".countries (
	country_id bpchar(2) NOT NULL,
	country_name varchar(40) NULL,
	region_id int4 NULL,
	CONSTRAINT countries_pkey PRIMARY KEY (country_id),
	CONSTRAINT countries_region_id_fkey FOREIGN KEY (region_id) REFERENCES "HR".regions(region_id)
);


-- "HR".locations definition

-- Drop table

-- DROP TABLE "HR".locations;

CREATE TABLE "HR".locations (
	location_id int4 NOT NULL,
	street_address varchar(40) NULL,
	postal_code varchar(12) NULL,
	city varchar(30) NOT NULL,
	state_province varchar(25) NULL,
	country_id bpchar(2) NULL,
	CONSTRAINT locations_pkey PRIMARY KEY (location_id),
	CONSTRAINT locations_country_id_fkey FOREIGN KEY (country_id) REFERENCES "HR".countries(country_id)
);


-- "HR".departments definition

-- Drop table

-- DROP TABLE "HR".departments;

CREATE TABLE "HR".departments (
	department_id int4 NOT NULL,
	department_name varchar(30) NOT NULL,
	manager_id int4 NULL,
	location_id int4 NULL,
	CONSTRAINT departments_pkey PRIMARY KEY (department_id)
);


-- "HR".employees definition

-- Drop table

-- DROP TABLE "HR".employees;

CREATE TABLE "HR".employees (
	employee_id int4 NOT NULL,
	first_name varchar(20) NULL,
	last_name varchar(25) NOT NULL,
	email varchar(25) NOT NULL,
	phone_number varchar(20) NULL,
	hire_date date NOT NULL,
	job_id varchar(10) NOT NULL,
	salary numeric(8, 2) NULL,
	commission_pct numeric(2, 2) NULL,
	manager_id int4 NULL,
	department_id int4 NULL,
	CONSTRAINT employees_pkey PRIMARY KEY (employee_id)
);


-- "HR".job_history definition

-- Drop table

-- DROP TABLE "HR".job_history;

CREATE TABLE "HR".job_history (
	employee_id int4 NOT NULL,
	start_date date NOT NULL,
	end_date date NOT NULL,
	job_id varchar(10) NOT NULL,
	department_id int4 NULL,
	CONSTRAINT job_history_pkey PRIMARY KEY (employee_id, start_date)
);


-- "HR".departments foreign keys

ALTER TABLE "HR".departments ADD CONSTRAINT departments_location_id_fkey FOREIGN KEY (location_id) REFERENCES "HR".locations(location_id);
ALTER TABLE "HR".departments ADD CONSTRAINT departments_manager_id_fkey FOREIGN KEY (manager_id) REFERENCES "HR".employees(employee_id);


-- "HR".employees foreign keys

ALTER TABLE "HR".employees ADD CONSTRAINT employees_department_id_fkey FOREIGN KEY (department_id) REFERENCES "HR".departments(department_id);
ALTER TABLE "HR".employees ADD CONSTRAINT employees_job_id_fkey FOREIGN KEY (job_id) REFERENCES "HR".jobs(job_id);
ALTER TABLE "HR".employees ADD CONSTRAINT employees_manager_id_fkey FOREIGN KEY (manager_id) REFERENCES "HR".employees(employee_id);


-- "HR".job_history foreign keys

ALTER TABLE "HR".job_history ADD CONSTRAINT job_history_department_id_fkey FOREIGN KEY (department_id) REFERENCES "HR".departments(department_id);
ALTER TABLE "HR".job_history ADD CONSTRAINT job_history_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES "HR".employees(employee_id);
ALTER TABLE "HR".job_history ADD CONSTRAINT job_history_job_id_fkey FOREIGN KEY (job_id) REFERENCES "HR".jobs(job_id);
