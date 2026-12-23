-- a) Триггер любого типа на добавление нового помещения для кафедры – если комната 
-- с этим номером закреплена за др.кафедрой или факультетом, то она для данной кафедры 
-- не добавляется, выводится соотв.сообщение

-- Триггерная функция
CREATE OR REPLACE FUNCTION check_room()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

	IF EXISTS (
		SELECT 1
		FROM room r
		WHERE r.number = NEW.number
	) THEN
		RAISE NOTICE 'Помещение % уже занято. . .', NEW.number;
		RETURN null;
	END IF;

	RETURN NEW;
END;
$$;

-- Триггер
CREATE OR REPLACE TRIGGER trg_ins_check_room
BEFORE INSERT ON room
FOR EACH ROW
EXECUTE FUNCTION check_room();

-- Проверка
/*
BEGIN;

INSERT INTO room (number, faculty_id, department_id)
VALUES
    (102, 1, 2),
    (501, 1, 1),
    (502, 1, 2)
RETURNING *;

SELECT *
FROM room
WHERE number IN (102, 501, 502);

ROLLBACK;

SELECT *
FROM room
WHERE number IN (102, 501, 502);
*/


-- b)  Последующий триггер на изменение номера комнаты для сотрудника – если 
-- новая комната принадлежит не его кафедре, то номер не меняется, выводится соотв.сообщение

-- Триггерная функция
CREATE OR REPLACE FUNCTION check_employee_room()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

	IF NOT EXISTS (
		SELECT *
		FROM employee_department ed
		JOIN room r ON r.department_id = ed.department_id
		WHERE ed.employee_id = NEW.id
		  AND r.number = NEW.room_id
	) THEN
		RAISE EXCEPTION 'Помещение N% не принадлежит кафедре сотрудника №%. . .',
			NEW.room_id, NEW.id;
	END IF;

	RETURN null;
END;
$$;

-- Триггер
CREATE OR REPLACE TRIGGER tgr_upd_check_employee_room
AFTER UPDATE OF room_id ON employee
FOR EACH ROW
WHEN (OLD.room_id IS DISTINCT FROM NEW.room_id
 		AND NEW.room_id IS NOT NULL)
EXECUTE FUNCTION check_employee_room();

-- Проверка

/*
BEGIN;

SELECT *
FROM employee
WHERE id = 4

UPDATE employee
SET room_id = NULL
WHERE id = 4
RETURNING *;

UPDATE employee
SET room_id = 103
WHERE id = 4
RETURNING *;

UPDATE employee
SET room_id = 103
WHERE id IN (1, 2, 3)
RETURNING *;

ROLLBACK;
*/

-- c) Замещающий триггер на операцию удаления комнаты из списка помещений кафедры – если 
-- там размещаются сотрудники кафедры, то комната из списка не удаляется, выводится соотв.сообщение

-- VIEW
CREATE OR REPLACE VIEW department_rooms AS
SELECT
	number,
	phone,
	faculty_id,
	department_id
FROM room
WHERE department_id IS NOT NULL;

SELECT * FROM department_rooms;

-- Триггерная функция
CREATE OR REPLACE FUNCTION check_room_delete()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

	IF EXISTS (
		SELECT 1
		FROM employee e
		JOIN employee_department ed ON e.id = ed.employee_id
		WHERE e.room_id = OLD.number 
		  AND ed.department_id = OLD.department_id
	) THEN
		RAISE NOTICE 'В помещении N% размещаются сотрудники кафедры. . .', OLD.number;
		RETURN NULL;
	END IF;

	DELETE FROM room
	WHERE number = OLD.number;

	RETURN OLD;
END;
$$;

-- Триггер
CREATE OR REPLACE TRIGGER trg_del_check_room
INSTEAD OF DELETE ON department_rooms
FOR EACH ROW
EXECUTE FUNCTION check_room_delete();





