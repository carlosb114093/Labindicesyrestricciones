SET SERVEROUTPUT ON;

-- TAREA 1) Iniciar sesion con el usuario hr.
--   * En SQL Developer: se usó la conexion creada con usuario hr / password hr
--     (Hostname=localhost, Port=1521, Service name=FREEPDB1).

SHOW USER;
SELECT USER AS usuario_actual FROM dual;

-- TAREA 2) Consultar los indices disponibles en EMPLOYEES y DEPARTMENTS.

-- 2.a) Lista de indices (nombre, tabla y si son unicos):
SELECT index_name, table_name, uniqueness
FROM   user_indexes
WHERE  table_name IN ('EMPLOYEES','DEPARTMENTS')
ORDER  BY table_name, index_name;

-- 2.b) Detalle de las columnas que componen cada indice:
SELECT index_name, table_name, column_name, column_position
FROM   user_ind_columns
WHERE  table_name IN ('EMPLOYEES','DEPARTMENTS')
ORDER  BY table_name, index_name, column_position;


-- TAREA 3) Desactivar las restricciones de EMPLOYEES y DEPARTMENTS.
-- DEPARTMENTS
ALTER TABLE departments DISABLE CONSTRAINT dept_id_pk CASCADE;  -- PK (+ FKs que la referencian)
ALTER TABLE departments DISABLE CONSTRAINT dept_loc_fk;         -- FK a locations
ALTER TABLE departments DISABLE CONSTRAINT dept_mgr_fk;         -- FK a employees
ALTER TABLE departments DISABLE CONSTRAINT dept_name_nn;        -- NOT NULL de department_name

-- EMPLOYEES
ALTER TABLE employees DISABLE CONSTRAINT emp_emp_id_pk CASCADE; -- PK (+ FKs que la referencian)
ALTER TABLE employees DISABLE CONSTRAINT emp_dept_fk;           -- FK a departments
ALTER TABLE employees DISABLE CONSTRAINT emp_job_fk;            -- FK a jobs
ALTER TABLE employees DISABLE CONSTRAINT emp_manager_fk;        -- FK reflexiva (jefe)
ALTER TABLE employees DISABLE CONSTRAINT emp_email_uk;          -- UNIQUE email
ALTER TABLE employees DISABLE CONSTRAINT emp_salary_min;        -- CHECK salary > 0
ALTER TABLE employees DISABLE CONSTRAINT emp_last_name_nn;      -- NOT NULL last_name
ALTER TABLE employees DISABLE CONSTRAINT emp_email_nn;          -- NOT NULL email
ALTER TABLE employees DISABLE CONSTRAINT emp_hire_date_nn;      -- NOT NULL hire_date
ALTER TABLE employees DISABLE CONSTRAINT emp_job_nn;            -- NOT NULL job_id

-- Comprobacion: todas deben aparecer con STATUS = DISABLED
SELECT table_name, constraint_name, constraint_type, status
FROM   user_constraints
WHERE  table_name IN ('EMPLOYEES','DEPARTMENTS')
ORDER  BY table_name, constraint_name;

-- TAREA 4) Insertar tuplas que NO cumplen las restricciones.
--   Nota: Al estar las restricciones DESACTIVADAS, estas inserciones SE PERMITEN.
-- DEPARTMENTS:
INSERT INTO departments (department_id, department_name, manager_id, location_id)
VALUES (9999, NULL, 88888, 7777);

-- EMPLOYEES:
INSERT INTO employees (employee_id, first_name, last_name, email, phone_number,
                       hire_date, job_id, salary, commission_pct, manager_id, department_id)
VALUES (9999, 'Prueba', NULL, NULL, NULL, SYSDATE, 'NO_JOB', -1000, NULL, NULL, 7777);

COMMIT;


-- Comprobacion: las filas invalidas se han insertado (id 9999)
SELECT * FROM departments WHERE department_id = 9999;
SELECT employee_id, last_name, email, job_id, salary, department_id
FROM   employees WHERE employee_id = 9999;

-- TAREA 5) Volver a establecer (reactivar) las restricciones.
-- 5.1) PRIMER INTENTO sin limpiar los datos -> PRODUCE ERROR.

ALTER TABLE departments ENABLE CONSTRAINT dept_name_nn;   -- ORA-02296: hay nombre NULL
ALTER TABLE employees   ENABLE CONSTRAINT emp_salary_min; -- ORA-02293: salario -1000 viola CHECK

-- 5.2) Solucion: eliminar (o corregir) las filas invalidas y luego reactivar.
DELETE FROM departments WHERE department_id = 9999;
DELETE FROM employees   WHERE employee_id  = 9999;
COMMIT;

-- 5.3) Reactivar TODAS las restricciones (PK/UNIQUE primero, luego NN/CHECK,
--      y por ultimo las FK, que necesitan su PK referenciada ya activa).
-- Claves primarias y unica:
ALTER TABLE departments ENABLE CONSTRAINT dept_id_pk;
ALTER TABLE employees   ENABLE CONSTRAINT emp_emp_id_pk;
ALTER TABLE employees   ENABLE CONSTRAINT emp_email_uk;
-- NOT NULL y CHECK:
ALTER TABLE departments ENABLE CONSTRAINT dept_name_nn;
ALTER TABLE employees   ENABLE CONSTRAINT emp_salary_min;
ALTER TABLE employees   ENABLE CONSTRAINT emp_last_name_nn;
ALTER TABLE employees   ENABLE CONSTRAINT emp_email_nn;
ALTER TABLE employees   ENABLE CONSTRAINT emp_hire_date_nn;
ALTER TABLE employees   ENABLE CONSTRAINT emp_job_nn;
-- Claves ajenas:
ALTER TABLE departments ENABLE CONSTRAINT dept_loc_fk;
ALTER TABLE departments ENABLE CONSTRAINT dept_mgr_fk;
ALTER TABLE employees   ENABLE CONSTRAINT emp_dept_fk;
ALTER TABLE employees   ENABLE CONSTRAINT emp_job_fk;
ALTER TABLE employees   ENABLE CONSTRAINT emp_manager_fk;
-- FKs de JOB_HISTORY que se desactivaron por el CASCADE de las PK:
ALTER TABLE job_history ENABLE CONSTRAINT jhist_dept_fk;
ALTER TABLE job_history ENABLE CONSTRAINT jhist_emp_fk;

-- Comprobacion: todas deben volver a STATUS = ENABLED
SELECT table_name, constraint_name, constraint_type, status
FROM   user_constraints
WHERE  table_name IN ('EMPLOYEES','DEPARTMENTS','JOB_HISTORY')
ORDER  BY table_name, constraint_name;
-- TAREA 6) Crear un duplicado de DEPARTMENTS llamado DEPARTMENTS2.
CREATE TABLE departments2 AS SELECT * FROM departments;

SELECT COUNT(*) AS filas_departments2 FROM departments2;

-- TAREA 7) Insertar tres tuplas en DEPARTMENTS2.
INSERT INTO departments2 (department_id, department_name, manager_id, location_id)
VALUES (300, 'Innovacion', NULL, NULL);

INSERT INTO departments2 (department_id, department_name, manager_id, location_id)
VALUES (310, 'Calidad', NULL, NULL);

INSERT INTO departments2 (department_id, department_name, manager_id, location_id)
VALUES (320, 'Formacion', NULL, NULL);

COMMIT;

-- TAREA 8) Cerrar sesion.
--- DISCONNECT;

-- TAREA 9) Consultar la tabla DEPARTMENTS2.
-- CONNECT hr/hr@localhost:1521/FREEPDB1
SELECT * FROM departments2 WHERE department_id IN (300,310,320) ORDER BY department_id;

-- TAREA 10) Bloque anonimo que indica el COMIENZO y la FINALIZACION de una
--           transaccion sobre DEPARTMENTS2.

SET SERVEROUTPUT ON;
BEGIN
   DBMS_OUTPUT.PUT_LINE('=== COMIENZO de la transaccion sobre DEPARTMENTS2 ===');

   INSERT INTO departments2 (department_id, department_name, manager_id, location_id)
   VALUES (330, 'Investigacion', NULL, NULL);

   UPDATE departments2
      SET department_name = 'Innovacion y Desarrollo'
    WHERE department_id = 300;

   COMMIT;  -- <-- finaliza la transaccion confirmando los cambios

   DBMS_OUTPUT.PUT_LINE('=== FIN de la transaccion: cambios CONFIRMADOS (COMMIT) ===');
EXCEPTION
   WHEN OTHERS THEN
      ROLLBACK;  -- si algo falla, se deshace toda la transaccion
      DBMS_OUTPUT.PUT_LINE('=== Transaccion DESHECHA (ROLLBACK). Error: ' || SQLERRM);
      RAISE;
END;
/

-- TAREA 11) Como deshacer una transaccion en Oracle.
-- Estado de partida:
SELECT COUNT(*) AS antes FROM departments2;

INSERT INTO departments2 (department_id, department_name) VALUES (900, 'Temporal A');
SAVEPOINT punto_1;
INSERT INTO departments2 (department_id, department_name) VALUES (910, 'Temporal B');

-- Deshacer SOLO hasta el savepoint: se elimina 'Temporal B', se mantiene 'Temporal A'
ROLLBACK TO punto_1;
SELECT COUNT(*) AS tras_rollback_to_savepoint FROM departments2;

-- Deshacer TODA la transaccion: tambien se elimina 'Temporal A'
ROLLBACK;
SELECT COUNT(*) AS tras_rollback_total FROM departments2;
-- NOTA: una vez hecho COMMIT ya NO se puede deshacer con ROLLBACK
--       (para revertir cambios ya confirmados se usaria Flashback).

-- TAREA 12 y 13) (Teoria - ver el documento de respuestas)
--   Consultas utiles para evidenciar los redo logs y el modo de archivado:
-- (Estas dos consultas requieren un usuario con privilegios, p.ej. SYSTEM)
-- SELECT name, log_mode FROM v$database;          -- NOARCHIVELOG / ARCHIVELOG
-- SELECT group#, members, status, bytes/1024/1024 AS mb FROM v$log ORDER BY group#;
