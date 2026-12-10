-- =====================================================================
-- ejecutar_todo.sql: script maestro para SQL*Plus
-- Ejecutar desde la carpeta raiz de la entrega (la que contiene SQL/ y
-- evidencia/), con un usuario de pruebas (no SYS/SYSTEM):
--     sqlplus -s usuario/clave@localhost:1521/XEPDB1 @SQL/ejecutar_todo.sql
-- Para ver bien los acentos en Windows: set NLS_LANG=AMERICAN_AMERICA.AL32UTF8
-- Se puede ejecutar varias veces: 01_estructura.sql borra y recrea todo.
-- En SQL Developer: abrir cada script en orden (01..06) y ejecutarlo con F5.
-- =====================================================================
SET DEFINE OFF
SET SQLBLANKLINES ON
SET FEEDBACK ON
SET SERVEROUTPUT ON
SET LINESIZE 200
SET TRIMSPOOL ON
ALTER SESSION SET NLS_DATE_FORMAT = 'DD/MM/YYYY HH24:MI:SS';

SPOOL evidencia/oracle_instalacion.txt
PROMPT === 01_estructura.sql ===
@@01_estructura.sql
PROMPT === 02_triggers.sql ===
@@02_triggers.sql
PROMPT === 03_servicios.sql ===
@@03_servicios.sql
PROMPT === 04_datos_prueba.sql ===
@@04_datos_prueba.sql
PROMPT === Errores de compilacion (debe quedar vacio) ===
SELECT name, type, line, text FROM user_errors ORDER BY name, line;
PROMPT === Resumen de objetos ===
SELECT object_type, status, COUNT(*) AS cantidad FROM user_objects
WHERE object_type IN ('TABLE', 'VIEW', 'SEQUENCE', 'TRIGGER', 'PROCEDURE', 'INDEX')
GROUP BY object_type, status ORDER BY object_type;
PROMPT === Objetos creados ===
COLUMN object_name FORMAT A30
SELECT object_type, object_name, status FROM user_objects
WHERE object_type IN ('TABLE', 'VIEW', 'SEQUENCE', 'TRIGGER', 'PROCEDURE')
ORDER BY object_type, object_name;
SPOOL OFF

SPOOL evidencia/oracle_pruebas.txt
SET ECHO ON
@@05_pruebas.sql
SET ECHO OFF
SPOOL OFF

SPOOL evidencia/plan_parte3.txt
SET ECHO ON
@@06_plan_ejecucion.sql
SET ECHO OFF
SPOOL OFF
EXIT
