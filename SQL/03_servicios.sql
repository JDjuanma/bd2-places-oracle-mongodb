-- =====================================================================
-- 03_servicios.sql: servicios 2.1 a 2.8 (procedimientos PL/SQL)
-- ---------------------------------------------------------------------
-- Criterios comunes:
-- * Todos los servicios son PROCEDIMIENTOS (hacen DML; una funcion no debe).
-- * Primero se validan TODOS los datos (sin DML); recien despues se modifica.
--   Si una validacion falla, RAISE_APPLICATION_ERROR corta la llamada y
--   Oracle deshace lo hecho por esa llamada: todo queda como estaba.
-- * Existencia y estado se verifican con SELECT COUNT(*) INTO (nunca lanza
--   NO_DATA_FOUND) para dar un mensaje propio en lugar del error de FK/CHECK.
-- * Un codigo de error distinto por cada validacion: -20101 .. -20899.
-- * No se hace COMMIT dentro de los servicios: lo decide quien los invoca.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 2.1 Crear un lugar. p_contenedor, p_propietaria, p_telefono y p_sitio
-- son opcionales: se pasa NULL cuando no corresponden. Otros telefonos o
-- sitios se agregan luego con INSERT en telefono_lugar / web_lugar.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_crear_lugar (
    p_nombre      IN lugar.nombre%TYPE,
    p_calle       IN lugar.calle%TYPE,
    p_numero      IN lugar.numero%TYPE,
    p_ciudad      IN lugar.ciudad%TYPE,
    p_pais        IN lugar.pais%TYPE,
    p_latitud     IN lugar.latitud%TYPE,
    p_longitud    IN lugar.longitud%TYPE,
    p_estado      IN lugar.estado%TYPE,
    p_categoria   IN lugar.categoria_id%TYPE,
    p_contenedor  IN lugar.contenedor_id%TYPE,
    p_propietaria IN administracion.propietaria_id%TYPE,
    p_telefono    IN telefono_lugar.telefono%TYPE,
    p_sitio       IN web_lugar.sitio%TYPE,
    p_id          OUT lugar.id%TYPE) AS
    v_cant NUMBER;
BEGIN
    IF p_nombre IS NULL OR p_calle IS NULL OR p_numero IS NULL OR p_ciudad IS NULL OR p_pais IS NULL
       OR p_latitud IS NULL OR p_longitud IS NULL OR p_estado IS NULL OR p_categoria IS NULL THEN
        RAISE_APPLICATION_ERROR(-20101, 'Faltan datos obligatorios del lugar (nombre, dirección, coordenadas, estado o categoría)');
    END IF;

    IF p_estado NOT IN ('Operativo', 'Cerrado temporalmente', 'Cerrado definitivamente') THEN
        RAISE_APPLICATION_ERROR(-20102, 'Estado de lugar inválido: ' || p_estado);
    END IF;

    IF p_latitud NOT BETWEEN -90 AND 90 OR p_longitud NOT BETWEEN -180 AND 180 THEN
        RAISE_APPLICATION_ERROR(-20103, 'Coordenadas fuera de rango');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM categoria WHERE id = p_categoria;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20104, 'La categoría ' || p_categoria || ' no existe');
    END IF;

    IF p_contenedor IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cant FROM lugar WHERE id = p_contenedor;
        IF v_cant = 0 THEN
            RAISE_APPLICATION_ERROR(-20105, 'El lugar contenedor ' || p_contenedor || ' no existe');
        END IF;
    END IF;

    IF p_propietaria IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cant FROM propietaria WHERE cuenta_id = p_propietaria;
        IF v_cant = 0 THEN
            RAISE_APPLICATION_ERROR(-20106, 'La cuenta ' || p_propietaria || ' no es una propietaria verificada');
        END IF;

        SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_propietaria AND estado = 'Activa';
        IF v_cant = 0 THEN
            RAISE_APPLICATION_ERROR(-20107, 'La cuenta propietaria ' || p_propietaria || ' está suspendida');
        END IF;
    END IF;

    p_id := seq_lugar.NEXTVAL;

    INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id, contenedor_id)
    VALUES (p_id, p_nombre, p_calle, p_numero, p_ciudad, p_pais, p_latitud, p_longitud, p_estado, p_categoria, p_contenedor);

    IF p_propietaria IS NOT NULL THEN
        INSERT INTO administracion (lugar_id, propietaria_id, desde)
        VALUES (p_id, p_propietaria, SYSDATE);
    END IF;

    IF p_telefono IS NOT NULL THEN
        INSERT INTO telefono_lugar (lugar_id, telefono) VALUES (p_id, p_telefono);
    END IF;

    IF p_sitio IS NOT NULL THEN
        INSERT INTO web_lugar (lugar_id, sitio) VALUES (p_id, p_sitio);
    END IF;

    DBMS_OUTPUT.PUT_LINE('Lugar creado: ' || p_id || ' - ' || p_nombre);
END;
/

-- ---------------------------------------------------------------------
-- 2.2 Transferir la titularidad de un lugar entre dos cuentas.
-- Las respuestas ya publicadas conservan la propietaria que las escribio.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_transferir_titularidad (
    p_lugar   IN administracion.lugar_id%TYPE,
    p_origen  IN administracion.propietaria_id%TYPE,
    p_destino IN administracion.propietaria_id%TYPE) AS
    v_cant NUMBER;
BEGIN
    IF p_lugar IS NULL OR p_origen IS NULL OR p_destino IS NULL THEN
        RAISE_APPLICATION_ERROR(-20201, 'Debe indicar el lugar, la cuenta que transfiere y la que recibe');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM lugar WHERE id = p_lugar;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20202, 'El lugar ' || p_lugar || ' no existe');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM administracion WHERE lugar_id = p_lugar AND propietaria_id = p_origen;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20203, 'La cuenta ' || p_origen || ' no administra el lugar ' || p_lugar);
    END IF;

    IF p_origen = p_destino THEN
        RAISE_APPLICATION_ERROR(-20204, 'La cuenta que recibe debe ser distinta de la que transfiere');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM propietaria WHERE cuenta_id = p_destino;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20205, 'La cuenta ' || p_destino || ' no es una propietaria verificada');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_origen AND estado = 'Activa';
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20206, 'La cuenta que transfiere (' || p_origen || ') está suspendida');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_destino AND estado = 'Activa';
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20207, 'La cuenta que recibe (' || p_destino || ') está suspendida');
    END IF;

    UPDATE administracion
    SET propietaria_id = p_destino,
        desde = SYSDATE
    WHERE lugar_id = p_lugar;

    DBMS_OUTPUT.PUT_LINE('Lugar ' || p_lugar || ' transferido de la cuenta ' || p_origen || ' a la cuenta ' || p_destino);
END;
/

-- ---------------------------------------------------------------------
-- 2.3 Subir una fotografia. El numero es correlativo dentro del lugar:
-- MAX + 1 calculado en el procedimiento (no en un trigger sobre foto, que
-- seria mutante). SELECT ... FOR UPDATE bloquea la fila del lugar para que
-- dos subidas simultaneas al mismo lugar no obtengan el mismo numero.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_subir_foto (
    p_lugar       IN foto.lugar_id%TYPE,
    p_cuenta      IN foto.autor%TYPE,
    p_toma        IN foto.toma%TYPE,
    p_descripcion IN foto.descripcion%TYPE,
    p_numero      OUT foto.numero%TYPE) AS
    v_cant  NUMBER;
    v_lugar lugar.id%TYPE;
BEGIN
    IF p_lugar IS NULL OR p_cuenta IS NULL OR p_toma IS NULL THEN
        RAISE_APPLICATION_ERROR(-20301, 'Debe indicar el lugar, la cuenta y la fecha en que se tomó la foto');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_cuenta;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20302, 'La cuenta ' || p_cuenta || ' no existe');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_cuenta AND estado = 'Activa';
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20303, 'La cuenta ' || p_cuenta || ' está suspendida: no puede subir fotografías');
    END IF;

    IF p_toma > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20305, 'La fecha en que se tomó la foto no puede ser futura');
    END IF;

    BEGIN
        SELECT id INTO v_lugar FROM lugar WHERE id = p_lugar FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20304, 'El lugar ' || p_lugar || ' no existe');
    END;

    SELECT NVL(MAX(numero), 0) + 1 INTO p_numero
    FROM foto
    WHERE lugar_id = p_lugar;

    INSERT INTO foto (lugar_id, numero, autor, toma, subida, descripcion)
    VALUES (p_lugar, p_numero, p_cuenta, p_toma, SYSDATE, p_descripcion);

    -- Puntos del guia: +1 por cada foto subida (si la cuenta no es guia, no cambia nada).
    UPDATE guia SET puntos = puntos + 1 WHERE cuenta_id = p_cuenta;

    DBMS_OUTPUT.PUT_LINE('Foto ' || p_numero || ' subida al lugar ' || p_lugar);
END;
/

-- ---------------------------------------------------------------------
-- 2.4 Suspender una cuenta. Sus resenas se conservan pero dejan de contar:
-- se recalcula la puntuacion de cada lugar que la cuenta reseno.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_suspender_cuenta (
    p_cuenta IN cuenta.id%TYPE) AS
    v_cant  NUMBER;
    v_media lugar.puntuacion%TYPE;
BEGIN
    IF p_cuenta IS NULL THEN
        RAISE_APPLICATION_ERROR(-20401, 'Debe indicar la cuenta a suspender');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_cuenta;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20402, 'La cuenta ' || p_cuenta || ' no existe');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_cuenta AND estado = 'Suspendida';
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20403, 'La cuenta ' || p_cuenta || ' ya está suspendida');
    END IF;

    -- Primero se suspende, asi el recalculo ya no la cuenta.
    UPDATE cuenta SET estado = 'Suspendida' WHERE id = p_cuenta;
    DBMS_OUTPUT.PUT_LINE('Cuenta ' || p_cuenta || ' suspendida');

    FOR r IN (SELECT lugar_id FROM resena WHERE autor = p_cuenta) LOOP
        SELECT ROUND(AVG(re.puntaje), 2) INTO v_media
        FROM resena re
        JOIN cuenta c ON c.id = re.autor
        WHERE re.lugar_id = r.lugar_id
          AND c.estado = 'Activa';

        UPDATE lugar SET puntuacion = v_media WHERE id = r.lugar_id;
        DBMS_OUTPUT.PUT_LINE('  Lugar ' || r.lugar_id || ' - nueva puntuación: ' || NVL(TO_CHAR(v_media), 'sin reseñas computables'));
    END LOOP;
END;
/

-- ---------------------------------------------------------------------
-- 2.5 Publicar una resena y retornar la puntuacion media del lugar (OUT).
-- Si la cuenta ya habia resenado el lugar, la resena se reemplaza: la
-- opinion nueva no hereda los me gusta ni la respuesta de la anterior, y
-- se descuentan esos me gusta de los puntos del autor si es guia.
-- Una resena nueva suma 1 punto al autor guia; un reemplazo no suma.
-- Un reemplazo cuenta como publicacion del dia para el limite de cinco.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_publicar_resena (
    p_cuenta  IN resena.autor%TYPE,
    p_lugar   IN resena.lugar_id%TYPE,
    p_puntaje IN resena.puntaje%TYPE,
    p_texto   IN resena.texto%TYPE,
    p_idioma  IN resena.idioma%TYPE,
    p_media   OUT lugar.puntuacion%TYPE) AS
    v_cant    NUMBER;
    v_existe  NUMBER;
    v_gustos  NUMBER;
BEGIN
    IF p_cuenta IS NULL OR p_lugar IS NULL OR p_puntaje IS NULL OR p_texto IS NULL OR p_idioma IS NULL THEN
        RAISE_APPLICATION_ERROR(-20501, 'Debe indicar cuenta, lugar, puntaje, texto e idioma de la reseña');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_cuenta;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20502, 'La cuenta ' || p_cuenta || ' no existe');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_cuenta AND estado = 'Activa';
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20503, 'La cuenta ' || p_cuenta || ' está suspendida: no puede publicar reseñas');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM lugar WHERE id = p_lugar;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20504, 'El lugar ' || p_lugar || ' no existe');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM lugar WHERE id = p_lugar AND estado = 'Cerrado definitivamente';
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20505, 'El lugar ' || p_lugar || ' está cerrado definitivamente: no admite reseñas');
    END IF;

    IF p_puntaje NOT BETWEEN 1 AND 5 OR p_puntaje <> TRUNC(p_puntaje) THEN
        RAISE_APPLICATION_ERROR(-20506, 'El puntaje debe ser un entero entre 1 y 5');
    END IF;

    -- Resenas de hoy en OTROS lugares (reemplazar la de hoy del mismo lugar no suma).
    SELECT COUNT(*) INTO v_cant
    FROM resena
    WHERE autor = p_cuenta
      AND lugar_id <> p_lugar
      AND TRUNC(publicada) = TRUNC(SYSDATE);
    IF v_cant >= 5 THEN
        RAISE_APPLICATION_ERROR(-20507, 'La cuenta ' || p_cuenta || ' ya publicó cinco reseñas hoy');
    END IF;

    SELECT COUNT(*) INTO v_existe FROM resena WHERE autor = p_cuenta AND lugar_id = p_lugar;

    IF v_existe > 0 THEN
        SELECT COUNT(*) INTO v_gustos FROM gusto WHERE autor = p_cuenta AND lugar_id = p_lugar;

        DELETE FROM gusto WHERE autor = p_cuenta AND lugar_id = p_lugar;
        DELETE FROM respuesta WHERE autor = p_cuenta AND lugar_id = p_lugar;
        UPDATE guia SET puntos = puntos - v_gustos WHERE cuenta_id = p_cuenta;

        UPDATE resena
        SET puntaje = p_puntaje, texto = p_texto, idioma = p_idioma, publicada = SYSDATE
        WHERE autor = p_cuenta AND lugar_id = p_lugar;
        DBMS_OUTPUT.PUT_LINE('Reseña de la cuenta ' || p_cuenta || ' sobre el lugar ' || p_lugar || ' reemplazada');
    ELSE
        INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma)
        VALUES (p_cuenta, p_lugar, p_puntaje, p_texto, SYSDATE, p_idioma);
        -- Puntos del guia: +1 por resena nueva (un reemplazo no suma).
        UPDATE guia SET puntos = puntos + 1 WHERE cuenta_id = p_cuenta;
        DBMS_OUTPUT.PUT_LINE('Reseña de la cuenta ' || p_cuenta || ' sobre el lugar ' || p_lugar || ' publicada');
    END IF;

    SELECT ROUND(AVG(re.puntaje), 2) INTO p_media
    FROM resena re
    JOIN cuenta c ON c.id = re.autor
    WHERE re.lugar_id = p_lugar
      AND c.estado = 'Activa';

    UPDATE lugar SET puntuacion = p_media WHERE id = p_lugar;

    DBMS_OUTPUT.PUT_LINE('Puntuación media del lugar ' || p_lugar || ': ' || p_media);
END;
/

-- ---------------------------------------------------------------------
-- 2.6 Responder una resena (solo la propietaria que administra el lugar).
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_responder_resena (
    p_propietaria IN respuesta.propietaria_id%TYPE,
    p_autor       IN respuesta.autor%TYPE,
    p_lugar       IN respuesta.lugar_id%TYPE,
    p_texto       IN respuesta.texto%TYPE,
    p_id          OUT respuesta.id%TYPE) AS
    v_cant NUMBER;
BEGIN
    IF p_propietaria IS NULL OR p_autor IS NULL OR p_lugar IS NULL OR p_texto IS NULL THEN
        RAISE_APPLICATION_ERROR(-20601, 'Debe indicar la propietaria, la reseña (autor y lugar) y el texto');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM resena WHERE autor = p_autor AND lugar_id = p_lugar;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20602, 'No existe una reseña de la cuenta ' || p_autor || ' sobre el lugar ' || p_lugar);
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_propietaria;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20603, 'La cuenta ' || p_propietaria || ' no existe');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_propietaria AND estado = 'Activa';
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20604, 'La cuenta ' || p_propietaria || ' está suspendida: no puede responder');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM administracion WHERE lugar_id = p_lugar AND propietaria_id = p_propietaria;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20605, 'La cuenta ' || p_propietaria || ' no administra el lugar ' || p_lugar);
    END IF;

    SELECT COUNT(*) INTO v_cant FROM respuesta WHERE autor = p_autor AND lugar_id = p_lugar;
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20606, 'La reseña ya tiene una respuesta');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM resena WHERE autor = p_autor AND lugar_id = p_lugar AND publicada >= SYSDATE;
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20607, 'La respuesta debe ser posterior a la publicación de la reseña');
    END IF;

    p_id := seq_respuesta.NEXTVAL;

    INSERT INTO respuesta (id, autor, lugar_id, propietaria_id, texto, fecha)
    VALUES (p_id, p_autor, p_lugar, p_propietaria, p_texto, SYSDATE);

    DBMS_OUTPUT.PUT_LINE('Respuesta ' || p_id || ' registrada para la reseña (' || p_autor || ', ' || p_lugar || ')');
END;
/

-- ---------------------------------------------------------------------
-- 2.7 Dar me gusta a una resena y actualizar los puntos del guia autor.
-- Supuesto de puntos del guia: +1 por resena vigente escrita, +1 por foto
-- subida y +1 por cada me gusta recibido en sus resenas.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_dar_me_gusta (
    p_cuenta IN gusto.cuenta_id%TYPE,
    p_autor  IN gusto.autor%TYPE,
    p_lugar  IN gusto.lugar_id%TYPE) AS
    v_cant   NUMBER;
    v_puntos guia.puntos%TYPE;
BEGIN
    IF p_cuenta IS NULL OR p_autor IS NULL OR p_lugar IS NULL THEN
        RAISE_APPLICATION_ERROR(-20701, 'Debe indicar la cuenta y la reseña (autor y lugar)');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_cuenta;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20702, 'La cuenta ' || p_cuenta || ' no existe');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM cuenta WHERE id = p_cuenta AND estado = 'Activa';
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20703, 'La cuenta ' || p_cuenta || ' está suspendida: no puede dar me gusta');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM resena WHERE autor = p_autor AND lugar_id = p_lugar;
    IF v_cant = 0 THEN
        RAISE_APPLICATION_ERROR(-20704, 'No existe una reseña de la cuenta ' || p_autor || ' sobre el lugar ' || p_lugar);
    END IF;

    IF p_cuenta = p_autor THEN
        RAISE_APPLICATION_ERROR(-20705, 'Una cuenta no puede dar me gusta a su propia reseña');
    END IF;

    SELECT COUNT(*) INTO v_cant FROM gusto WHERE cuenta_id = p_cuenta AND autor = p_autor AND lugar_id = p_lugar;
    IF v_cant > 0 THEN
        RAISE_APPLICATION_ERROR(-20706, 'La cuenta ' || p_cuenta || ' ya dio me gusta a esa reseña');
    END IF;

    INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha)
    VALUES (p_cuenta, p_autor, p_lugar, SYSDATE);

    SELECT COUNT(*) INTO v_cant FROM guia WHERE cuenta_id = p_autor;
    IF v_cant > 0 THEN
        UPDATE guia SET puntos = puntos + 1 WHERE cuenta_id = p_autor;
        SELECT puntos INTO v_puntos FROM guia WHERE cuenta_id = p_autor;
        DBMS_OUTPUT.PUT_LINE('Me gusta registrado. Puntos del guía ' || p_autor || ': ' || v_puntos);
    ELSE
        DBMS_OUTPUT.PUT_LINE('Me gusta registrado. La cuenta ' || p_autor || ' no es guía local: no acumula puntos');
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- 2.8 Ranking de los 10 guias locales con mas me gusta recibidos en los
-- ultimos 30 dias, en una ciudad, con filtro opcional por categoria
-- principal del lugar resenado (p_categoria DEFAULT NULL).
-- Supuestos: cuenta la fecha del me gusta; se excluyen guias suspendidos;
-- empate: por nombre y luego por id.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_ranking_guias (
    p_ciudad    IN lugar.ciudad%TYPE,
    p_categoria IN lugar.categoria_id%TYPE DEFAULT NULL) AS
    v_cant NUMBER;
    v_pos  NUMBER := 0;
BEGIN
    IF p_ciudad IS NULL THEN
        RAISE_APPLICATION_ERROR(-20801, 'Debe indicar la ciudad');
    END IF;

    IF p_categoria IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cant FROM categoria WHERE id = p_categoria;
        IF v_cant = 0 THEN
            RAISE_APPLICATION_ERROR(-20802, 'La categoría ' || p_categoria || ' no existe');
        END IF;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Ranking de guías - ' || p_ciudad || ' - categoría: ' || NVL(TO_CHAR(p_categoria), 'todas'));

    FOR r IN (SELECT c.id, c.nombre, g.nivel, COUNT(*) AS cantidad
              FROM gusto mg
              JOIN lugar l  ON l.id = mg.lugar_id
              JOIN guia g   ON g.cuenta_id = mg.autor
              JOIN cuenta c ON c.id = g.cuenta_id
              WHERE mg.fecha >= SYSDATE - 30
                AND l.ciudad = p_ciudad
                AND (p_categoria IS NULL OR l.categoria_id = p_categoria)
                AND c.estado = 'Activa'
              GROUP BY c.id, c.nombre, g.nivel
              ORDER BY cantidad DESC, c.nombre, c.id
              FETCH FIRST 10 ROWS ONLY) LOOP
        v_pos := v_pos + 1;
        DBMS_OUTPUT.PUT_LINE(v_pos || '. ' || r.nombre || ' | Nivel: ' || r.nivel || ' | Me gusta: ' || r.cantidad);
    END LOOP;

    IF v_pos = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Sin resultados');
    END IF;
END;
/
