-- =====================================================================
-- 06_plan_ejecucion.sql: Parte 3 - consulta de 4 tablas y plan de ejecucion
-- ---------------------------------------------------------------------
-- Pregunta de negocio: que resenas vigentes (de cuentas activas) tienen los
-- lugares de Montevideo, con la categoria principal del lugar y su
-- puntuacion media (dato derivado ya almacenado en lugar.puntuacion, por eso
-- la consulta no necesita GROUP BY).
-- Tablas: lugar, categoria, resena, cuenta.
-- ---------------------------------------------------------------------
-- Con pocas filas Oracle recorre todo y el plan no dice mucho: primero se
-- agrega un volumen moderado (ids >= 1000) con el patron FOR del Lab 6 y
-- un INSERT ... SELECT para las resenas (una sola sentencia: el trigger de
-- sentencia del limite diario se ejecuta una vez).
-- Comandos del plan: EXPLAIN PLAN FOR + DBMS_XPLAN.DISPLAY (ver informe).
-- =====================================================================
SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 200
COLUMN plan_table_output FORMAT A150

PROMPT [P3] Carga de volumen: 20000 cuentas, 5000 lugares en 1000 ciudades, ~40000 resenas
BEGIN
    FOR i IN 1000..20999 LOOP
        INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado)
        VALUES (i, 'cuenta' || i || '@example.org', 'Cuenta ' || i, 'Uruguay', 'es', SYSDATE - 400, 'Activa');
    END LOOP;

    -- La plataforma es global: cada ciudad tiene pocos lugares (5 por ciudad).
    FOR i IN 1000..5999 LOOP
        INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id)
        VALUES (i, 'Lugar ' || i, 'Calle ' || MOD(i, 50), TO_CHAR(i),
                CASE WHEN MOD(i, 1000) = 0 THEN 'Montevideo' ELSE 'Ciudad ' || MOD(i, 1000) END,
                'Uruguay', -34.9, -56.1, 'Operativo', MOD(i, 5) + 1);
    END LOOP;
END;
/

-- Cada cuenta resena los lugares cuyo id coincide modulo 2500 (2 lugares).
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma)
SELECT c.id, l.id, MOD(c.id + l.id, 5) + 1, 'Reseña de carga', SYSDATE - MOD(c.id, 200) - 1, 'es'
FROM cuenta c
JOIN lugar l ON MOD(l.id, 2500) = MOD(c.id, 2500)
WHERE c.id >= 1000
  AND l.id >= 1000;

-- Una de cada siete cuentas de carga queda suspendida.
UPDATE cuenta SET estado = 'Suspendida' WHERE id >= 1000 AND MOD(id, 7) = 0;

UPDATE lugar l
SET puntuacion = (SELECT ROUND(AVG(r.puntaje), 2)
                  FROM resena r
                  JOIN cuenta c ON c.id = r.autor
                  WHERE r.lugar_id = l.id
                    AND c.estado = 'Activa')
WHERE l.id >= 1000;
COMMIT;

-- Estadisticas para el optimizador por costos (cantidad de filas, bloques y
-- valores distintos). Sin ellas Oracle usa muestreo dinamico y valores por
-- defecto, y estima mal la selectividad de ciudad = 'Montevideo'.
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'CUENTA');
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'LUGAR');
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'CATEGORIA');
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'RESENA');

SELECT (SELECT COUNT(*) FROM cuenta) AS cuentas,
       (SELECT COUNT(*) FROM lugar) AS lugares,
       (SELECT COUNT(*) FROM categoria) AS categorias,
       (SELECT COUNT(*) FROM resena) AS resenas,
       (SELECT COUNT(*) FROM lugar WHERE ciudad = 'Montevideo') AS lugares_mvd
FROM dual;

PROMPT [P3] Estadisticas de las tablas (filas, bloques de 8 KB, largo medio de fila)
COLUMN table_name FORMAT A16
SELECT table_name, num_rows, blocks, avg_row_len FROM user_tables
WHERE table_name IN ('LUGAR', 'CATEGORIA', 'RESENA', 'CUENTA') ORDER BY table_name;
COLUMN column_name FORMAT A16
SELECT column_name, num_distinct FROM user_tab_col_statistics
WHERE table_name = 'LUGAR' AND column_name = 'CIUDAD';

PROMPT [P3] Indices existentes (Oracle crea un indice por cada PK y UNIQUE, no por las FK)
COLUMN index_name FORMAT A28
COLUMN table_name FORMAT A16
COLUMN column_name FORMAT A16
SELECT i.table_name, i.index_name, c.column_name, c.column_position
FROM user_indexes i
JOIN user_ind_columns c ON c.index_name = i.index_name
WHERE i.table_name IN ('LUGAR', 'CATEGORIA', 'RESENA', 'CUENTA')
ORDER BY i.table_name, i.index_name, c.column_position;

PROMPT [P3] Consulta (primeras filas del resultado)
COLUMN lugar FORMAT A20
COLUMN categoria FORMAT A18
COLUMN autor FORMAT A14
SELECT l.nombre AS lugar, k.nombre AS categoria, l.puntuacion, c.nombre AS autor, r.puntaje
FROM lugar l
JOIN categoria k ON k.id = l.categoria_id
JOIN resena r    ON r.lugar_id = l.id
JOIN cuenta c    ON c.id = r.autor
WHERE l.ciudad = 'Montevideo'
  AND c.estado = 'Activa'
ORDER BY l.nombre, c.nombre
FETCH FIRST 12 ROWS ONLY;

SELECT COUNT(*) AS filas_resultado
FROM lugar l
JOIN categoria k ON k.id = l.categoria_id
JOIN resena r    ON r.lugar_id = l.id
JOIN cuenta c    ON c.id = r.autor
WHERE l.ciudad = 'Montevideo'
  AND c.estado = 'Activa';

PROMPT [P3] Plan ANTES de la mejora
EXPLAIN PLAN SET STATEMENT_ID = 'antes' FOR
SELECT l.nombre AS lugar, k.nombre AS categoria, l.puntuacion, c.nombre AS autor, r.puntaje
FROM lugar l
JOIN categoria k ON k.id = l.categoria_id
JOIN resena r    ON r.lugar_id = l.id
JOIN cuenta c    ON c.id = r.autor
WHERE l.ciudad = 'Montevideo'
  AND c.estado = 'Activa'
ORDER BY l.nombre, c.nombre;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'antes', 'TYPICAL'));

PROMPT [P3] Mejora 1: indice B+ secundario sobre la FK resena(lugar_id)
PROMPT      (la PK de resena es (autor, lugar_id): no sirve para buscar solo por lugar)
CREATE INDEX idx_resena_lugar ON resena (lugar_id);

PROMPT [P3] Plan con idx_resena_lugar
EXPLAIN PLAN SET STATEMENT_ID = 'mejora1' FOR
SELECT l.nombre AS lugar, k.nombre AS categoria, l.puntuacion, c.nombre AS autor, r.puntaje
FROM lugar l
JOIN categoria k ON k.id = l.categoria_id
JOIN resena r    ON r.lugar_id = l.id
JOIN cuenta c    ON c.id = r.autor
WHERE l.ciudad = 'Montevideo'
  AND c.estado = 'Activa'
ORDER BY l.nombre, c.nombre;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'mejora1', 'TYPICAL'));

PROMPT [P3] Mejora 2: indice B+ secundario sobre el atributo de seleccion lugar(ciudad)
CREATE INDEX idx_lugar_ciudad ON lugar (ciudad);

PROMPT [P3] Plan con idx_resena_lugar e idx_lugar_ciudad
EXPLAIN PLAN SET STATEMENT_ID = 'despues' FOR
SELECT l.nombre AS lugar, k.nombre AS categoria, l.puntuacion, c.nombre AS autor, r.puntaje
FROM lugar l
JOIN categoria k ON k.id = l.categoria_id
JOIN resena r    ON r.lugar_id = l.id
JOIN cuenta c    ON c.id = r.autor
WHERE l.ciudad = 'Montevideo'
  AND c.estado = 'Activa'
ORDER BY l.nombre, c.nombre;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'despues', 'TYPICAL'));

PROMPT [P3] Estadisticas de los indices (BLEVEL = niveles del arbol B+ sin contar las hojas)
COLUMN index_name FORMAT A22
SELECT index_name, blevel, leaf_blocks, distinct_keys, clustering_factor FROM user_indexes
WHERE table_name IN ('LUGAR', 'CATEGORIA', 'RESENA', 'CUENTA') ORDER BY index_name;

DELETE FROM plan_table;
COMMIT;
