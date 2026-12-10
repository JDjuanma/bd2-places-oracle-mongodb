-- =====================================================================
-- 02_triggers.sql: restricciones no estructurales
-- ---------------------------------------------------------------------
-- * Reglas que leen OTRA tabla: trigger BEFORE ... FOR EACH ROW.
-- * Reglas que necesitan leer LA MISMA tabla que se modifica (ciclo de
--   contencion, solapamiento de horarios, 5 resenas por dia): un trigger de
--   fila daria ORA-04091 (tabla mutante). Se resuelven con un trigger de
--   SENTENCIA (AFTER, sin FOR EACH ROW), tecnica del material del curso
--   "Tablas mutantes" (s2_39, diap. 7): se ejecuta una vez terminada la
--   sentencia, puede consultar la tabla y, si encuentra una violacion,
--   RAISE_APPLICATION_ERROR deshace la sentencia completa.
-- * Fechas que no pueden ser futuras: un CHECK no admite SYSDATE, por eso
--   se controlan en el trigger de cada tabla.
-- Codigos de error de triggers: -20001 .. -20024 (catalogo en el informe).
-- =====================================================================

-- ---------------------------------------------------------------------
-- Fechas de alta, ingreso y verificacion no futuras
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_cuenta_fecha
BEFORE INSERT OR UPDATE OF alta ON cuenta
FOR EACH ROW
BEGIN
    IF :NEW.alta > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20001, 'La fecha de alta de la cuenta ' || :NEW.id || ' no puede ser futura');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_guia_fecha
BEFORE INSERT OR UPDATE OF ingreso ON guia
FOR EACH ROW
BEGIN
    IF :NEW.ingreso > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20002, 'La fecha de ingreso al programa de guías no puede ser futura');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_propietaria_fecha
BEFORE INSERT OR UPDATE OF verificada ON propietaria
FOR EACH ROW
BEGIN
    IF :NEW.verificada > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20003, 'La fecha de verificación de la titularidad no puede ser futura');
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- Lugar: sin ciclos de contencion (MUTACION -> trigger de sentencia)
-- Solo un UPDATE de contenedor_id puede crear un ciclo: en un INSERT el
-- lugar nuevo todavia no contiene a nadie. Para cada lugar contenido se
-- sube por la cadena de contenedores; si se vuelve al lugar de partida hay
-- ciclo. v_total acota la cantidad de pasos.
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_lugar_ciclo
AFTER UPDATE OF contenedor_id ON lugar
DECLARE
    v_actual lugar.contenedor_id%TYPE;
    v_pasos  NUMBER;
    v_total  NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_total FROM lugar;

    FOR r IN (SELECT id, contenedor_id FROM lugar WHERE contenedor_id IS NOT NULL) LOOP
        v_actual := r.contenedor_id;
        v_pasos := 0;
        WHILE v_actual IS NOT NULL AND v_actual <> r.id AND v_pasos < v_total LOOP
            SELECT contenedor_id INTO v_actual
            FROM lugar
            WHERE id = v_actual;
            v_pasos := v_pasos + 1;
        END LOOP;

        IF v_actual = r.id THEN
            RAISE_APPLICATION_ERROR(-20004, 'El lugar ' || r.id || ' quedaría contenido en sí mismo (ciclo de contención)');
        END IF;
    END LOOP;
END;
/

-- ---------------------------------------------------------------------
-- Categoria principal distinta de las secundarias (dos tablas, dos triggers)
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_lugar_principal
BEFORE INSERT OR UPDATE OF categoria_id ON lugar
FOR EACH ROW
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM secundaria
    WHERE lugar_id = :NEW.id
      AND categoria_id = :NEW.categoria_id;

    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20005, 'La categoría ' || :NEW.categoria_id || ' ya es secundaria del lugar ' || :NEW.id);
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_secundaria_principal
BEFORE INSERT OR UPDATE ON secundaria
FOR EACH ROW
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM lugar
    WHERE id = :NEW.lugar_id
      AND categoria_id = :NEW.categoria_id;

    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20006, 'La categoría ' || :NEW.categoria_id || ' es la principal del lugar ' || :NEW.lugar_id);
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- Horarios: solo lugares operativos; turnos sin solapamiento
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_horario_operativo
BEFORE INSERT OR UPDATE ON horario
FOR EACH ROW
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM lugar
    WHERE id = :NEW.lugar_id
      AND estado <> 'Operativo';

    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20007, 'El lugar ' || :NEW.lugar_id || ' no está operativo: no puede publicar horarios');
    END IF;
END;
/

-- MUTACION: comparar con los otros turnos del mismo lugar y dia lee horario.
CREATE OR REPLACE TRIGGER trg_horario_solapamiento
AFTER INSERT OR UPDATE ON horario
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM horario h1
    JOIN horario h2 ON h2.lugar_id = h1.lugar_id
                   AND h2.dia = h1.dia
                   AND h2.apertura > h1.apertura
                   AND h2.apertura < h1.cierre;

    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20008, 'Hay turnos superpuestos para un mismo lugar y día');
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- Administracion: propietaria activa, verificada antes del inicio, fecha no futura
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_administracion_reglas
BEFORE INSERT OR UPDATE ON administracion
FOR EACH ROW
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM cuenta
    WHERE id = :NEW.propietaria_id
      AND estado = 'Suspendida';
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20009, 'La cuenta ' || :NEW.propietaria_id || ' está suspendida: no puede administrar lugares');
    END IF;

    SELECT COUNT(*) INTO v_cant
    FROM propietaria
    WHERE cuenta_id = :NEW.propietaria_id
      AND verificada > :NEW.desde;
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20010, 'La administración no puede comenzar antes de la verificación de la propietaria');
    END IF;

    IF :NEW.desde > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20011, 'La fecha de inicio de la administración no puede ser futura');
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- Fotos: cuenta activa y fecha de subida no futura (toma <= subida es CHECK)
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_foto_reglas
BEFORE INSERT OR UPDATE OF autor, toma, subida ON foto
FOR EACH ROW
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM cuenta
    WHERE id = :NEW.autor
      AND estado = 'Suspendida';
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20012, 'La cuenta ' || :NEW.autor || ' está suspendida: no puede subir fotografías');
    END IF;

    IF :NEW.subida > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20013, 'La fecha de subida de la fotografía no puede ser futura');
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- Resenas: cuenta activa, lugar no cerrado definitivamente, fecha no futura
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_resena_reglas
BEFORE INSERT OR UPDATE ON resena
FOR EACH ROW
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM cuenta
    WHERE id = :NEW.autor
      AND estado = 'Suspendida';
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20014, 'La cuenta ' || :NEW.autor || ' está suspendida: no puede publicar reseñas');
    END IF;

    SELECT COUNT(*) INTO v_cant
    FROM lugar
    WHERE id = :NEW.lugar_id
      AND estado = 'Cerrado definitivamente';
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20015, 'El lugar ' || :NEW.lugar_id || ' está cerrado definitivamente: no admite reseñas');
    END IF;

    IF :NEW.publicada > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20016, 'La fecha de publicación de la reseña no puede ser futura');
    END IF;
END;
/

-- MUTACION: contar las resenas del dia lee resena. Un reemplazo (UPDATE de
-- publicada) tambien cuenta como publicacion del dia.
CREATE OR REPLACE TRIGGER trg_resena_limite_diario
AFTER INSERT OR UPDATE OF autor, publicada ON resena
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM (SELECT autor
          FROM resena
          GROUP BY autor, TRUNC(publicada)
          HAVING COUNT(*) > 5);

    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20017, 'Una cuenta no puede publicar más de cinco reseñas en un mismo día');
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- Me gusta: cuenta activa, posterior a la resena, fecha no futura
-- (no dar me gusta a la propia resena es CHECK ck_gusto_no_propia)
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_gusto_reglas
BEFORE INSERT OR UPDATE ON gusto
FOR EACH ROW
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM cuenta
    WHERE id = :NEW.cuenta_id
      AND estado = 'Suspendida';
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20018, 'La cuenta ' || :NEW.cuenta_id || ' está suspendida: no puede dar me gusta');
    END IF;

    SELECT COUNT(*) INTO v_cant
    FROM resena
    WHERE autor = :NEW.autor
      AND lugar_id = :NEW.lugar_id
      AND publicada > :NEW.fecha;
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20019, 'El me gusta no puede ser anterior a la publicación de la reseña');
    END IF;

    IF :NEW.fecha > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20020, 'La fecha del me gusta no puede ser futura');
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- Respuestas: propietaria activa, que administra el lugar, posterior a la
-- resena y no futura (una respuesta por resena es UNIQUE)
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_respuesta_reglas
BEFORE INSERT OR UPDATE OF autor, lugar_id, propietaria_id, fecha ON respuesta
FOR EACH ROW
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM cuenta
    WHERE id = :NEW.propietaria_id
      AND estado = 'Suspendida';
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20021, 'La cuenta ' || :NEW.propietaria_id || ' está suspendida: no puede responder');
    END IF;

    SELECT COUNT(*) INTO v_cant
    FROM administracion
    WHERE lugar_id = :NEW.lugar_id
      AND propietaria_id = :NEW.propietaria_id;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20022, 'Solo la propietaria que administra el lugar ' || :NEW.lugar_id || ' puede responder sus reseñas');
    END IF;

    SELECT COUNT(*) INTO v_cant
    FROM resena
    WHERE autor = :NEW.autor
      AND lugar_id = :NEW.lugar_id
      AND publicada >= :NEW.fecha;
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20023, 'La respuesta debe ser posterior a la publicación de la reseña');
    END IF;

    IF :NEW.fecha > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20024, 'La fecha de la respuesta no puede ser futura');
    END IF;
END;
/
