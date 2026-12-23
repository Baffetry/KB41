-- a) Скалярная функция: по фамилии сотрудника выводит название его факультета

CREATE OR REPLACE FUNCTION get_employee_faculty(
	IN employee_last_name employee.last_name%type
)
RETURNS faculty.name%type
LANGUAGE plpgsql
AS $$
DECLARE 
	faculty_name faculty.name%type = null;
BEGIN
	SELECT f.name
	INTO faculty_name
	FROM employee e
	LEFT JOIN employee_faculty ef ON ef.employee_id = e.id
	LEFT JOIN faculty f ON f.id = ef.faculty_id
	WHERE e.last_name = employee_last_name;

	IF faculty_name IS NULL THEN
		RAISE EXCEPTION '% не работает на факультете. . .', employee_last_name;
	END IF;
	
	RETURN faculty_name;
END;
$$

-- Сотрудник + факультет
SELECT 
	e.last_name,
	f.name
FROM employee e
LEFT JOIN employee_faculty ef ON ef.employee_id = e.id
LEFT JOIN faculty f ON f.id = ef.faculty_id

-- Вызов функции
SELECT get_employee_faculty('Котов') AS faculty_name;

-- b) Inline-функция, возвращающая список телефонов кафедр заданного факультета

CREATE OR REPLACE FUNCTION get_departments_phone_by_faculty(
	IN faculty_name faculty.name%type
)
RETURNS table (
	department_name department.name%type,
	department_phone department.phone%type
)
LANGUAGE sql
AS $$
	SELECT
		d.name,
		d.phone
	FROM department d
	JOIN faculty f ON f.id = d.faculty_id
	WHERE f.name = faculty_name
	ORDER BY d.name;
$$

-- Факультет + кафедра + телефон кафедры
SELECT
	f.name AS faculty_name,
	d.name AS department_name,
	d.phone
FROM faculty f
JOIN department d ON d.faculty_id = f.id
WHERE f.name = 'Математический'
ORDER BY d.name

-- Вызов функции
SELECT *
FROM get_departments_phone_by_faculty('Математический')

-- c) Multi-statement-функция, выдающая количество различных должностей по 
-- кафедрам заданного факультета в виде:
-- Кафедра |лаборант|ассистент|преподаватель|старший преподаватель |доцент|профессор

DROP FUNCTION get_amount_employees_by_job_on_faculty(
	IN faculty_name faculty.name%type
);

CREATE FUNCTION get_amount_employees_by_job_on_faculty(
	IN faculty_name faculty.name%type
)
RETURNS table (
	"Кафедра" department.name%type,
	"Лаборант" int,
	"Ассистент" int,
	"Преподаватель" int,
	"Старший преподаватель" int,
	"Доцент" int,
	"Профессор" int
)
LANGUAGE plpgsql
AS $$
DECLARE 
	faculty_id_temp faculty.id%type;
BEGIN

	SELECT f.id
	INTO faculty_id_temp
	FROM faculty f
	WHERE f.name = faculty_name;

	IF NOT FOUND THEN
		RAISE EXCEPTION 'Факультет % не найден. . .', faculty_name;
	END IF;

	RETURN QUERY
		SELECT 
			d.name AS "Кафедра",
			count(jt.id) FILTER (where jt.name = 'Лаборант')::INT,
			count(jt.id) FILTER (where jt.name = 'Ассистент')::INT,
			count(jt.id) FILTER (where jt.name = 'Преподаватель')::INT,
			count(jt.id) FILTER (where jt.name = 'Старший преподаватель')::INT,
			count(jt.id) FILTER (where jt.name = 'Доцент')::INT,
			count(jt.id) FILTER (where jt.name = 'Профессор')::INT
		FROM department d
		LEFT JOIN employee_department ed ON d.id = ed.department_id
		LEFT JOIN job_title jt ON jt.id = ed.job_title_id
		WHERE d.faculty_id = faculty_id_temp
		GROUP BY d.id, d.name
		ORDER BY d.name;
END;
$$

-- Факультет + кафедра + имя сотрудника + должность сотрудника
SELECT 
	f.id AS faculty_id,
    f.name AS faculty,
    d.name AS department,
    e.last_name AS employee_name,
    jt.name AS job_title
FROM faculty f
JOIN department d ON d.faculty_id = f.id
JOIN employee_department ed ON ed.department_id = d.id
JOIN employee e ON ed.employee_id = e.id
JOIN job_title jt ON jt.id = ed.job_title_id
WHERE f.name = 'Экономический'
ORDER BY d.name, jt.name;

-- Вызов функции
SELECT *
FROM get_amount_employees_by_job_on_faculty('Экономический')