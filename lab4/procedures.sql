-- a) Сформировать список руководителей и секретарей 
-- факультетов с телефонами и номерами комнат.

CREATE OR REPLACE PROCEDURE get_faculty_menagment()
LANGUAGE plpgsql
AS $$
DECLARE
	result REFCURSOR = 'result';
BEGIN
	OPEN result FOR
		SELECT
			f.name AS faculty_name,
			e.last_name,
			e.first_name,
			e.middle_name,
			jt.name AS job_name
		FROM employee e
		JOIN employee_faculty ef ON e.id = ef.employee_id
		JOIN faculty f ON f.id = ef.faculty_id
		JOIN job_title jt ON jt.id = ef.job_title_id
		WHERE jt.name IN (
			'Декан',
            'Работник деканата'
		)
		ORDER BY f.name;
END;
$$

CALL get_faculty_menagment();
FETCH ALL FROM result;


-- b) Процедура, на входе получающая название факультета 
-- и формирующая список комнат, которые занимают все кафедры факультета, 
-- и общефакультетских помещений

DROP PROCEDURE get_faculty_rooms(
	IN faculty_name faculty.name%type
)

CREATE OR REPLACE PROCEDURE get_faculty_rooms(
	IN faculty_name faculty.name%type
)
LANGUAGE plpgsql
AS $$
DECLARE
	result REFCURSOR = 'result';
BEGIN
	OPEN result FOR
		SELECT
			r.number AS room_number,
			f.name AS faculty_name,
			d.name AS department_name,
			r.phone
		FROM room r
		JOIN faculty f ON f.id = r.faculty_id
		LEFT JOIN department d ON f.id = d.faculty_id
		WHERE f.name = faculty_name
		ORDER BY r.number, f.name;
END;
$$

SELECT name FROM faculty;

CALL get_faculty_rooms('Юридический');
FETCH ALL FROM result;

-- c) Процедура, на входе получающая номер комнаты, выходной параметр 
-- –название факультета, которому она принадлежит

CREATE OR REPLACE PROCEDURE get_room_faculty(
	IN p_room_number room.number%type,
	INOUT p_faculty_name faculty.name%type DEFAULT null
)
LANGUAGE plpgsql
AS $$
BEGIN
	
	SELECT f.name
	INTO p_faculty_name
	FROM faculty f
	JOIN room r ON f.id = r.faculty_id
	WHERE r.number = p_room_number;

	IF NOT FOUND THEN
		RAISE EXCEPTION 'Комната %d не найдена. . .', p_room_number;
	END IF;

	IF p_faculty_name IS NULL THEN
		RAISE EXCEPTION 'Комната %d не привязана к факультету. . .', p_room_number; 
	END IF;
END
$$

-- факультеты + их помещения
SELECT f.name, r.number
FROM faculty f
JOIN room r ON f.id = r.faculty_id;

CALL get_room_faculty(406);

-- d) Процедура, вызывающая вложенную процедуру, которая находит среднюю 
-- численность сотрудников в одой комнате, а сама формирует список комнат 
-- с численностью сотрудников > средней в форме: факультет, кафедра, комната, 
-- количество сотрудников

-- Среднее
CREATE OR REPLACE PROCEDURE get_avg_employees(
	OUT avg_employees numeric
)
LANGUAGE plpgsql
AS $$
BEGIN
	SELECT avg(employee_count)
	INTO avg_employees
	FROM (
		SELECT count(e.id) AS employee_count
		FROM room r
		LEFT JOIN employee e ON e.room_id = r.number
		GROUP BY r.number
	);
END;
$$

CALL get_avg_employees(null);

-- Список комнат
CREATE OR REPLACE PROCEDURE get_room_large_avg()
LANGUAGE plpgsql
AS $$
DECLARE
	avg_employees numeric;
	result REFCURSOR = 'result';
BEGIN
	CALL get_avg_employees(avg_employees);
	
	OPEN result FOR
		SELECT
			f.name AS faculty_name,
			d.name AS department_name,
			r.number AS room_number,
			count(e.id) AS employee_count
		FROM room r
		LEFT JOIN faculty f ON f.id = r.faculty_id
		LEFT JOIN department d ON d.id = r.department_id
		LEFT JOIN employee e ON e.room_id = r.number
		GROUP BY f.name, d.name, r.number
		HAVING count(e.id) > avg_employees
		ORDER BY r.number;
END;
$$

CALL get_room_large_avg();
FETCH ALL FROM result;

