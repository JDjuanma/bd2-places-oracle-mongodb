-- =====================================================================
-- 05_pruebas.sql: pruebas de restricciones (Parte 1) y servicios (Parte 2)
-- Cada caso de error viola UNA sola condicion y su PROMPT indica el codigo
-- esperado. Los errores ORA-06512 / ORA-04088 que acompanan a un ORA-200xx
-- solo indican la linea del trigger o procedimiento que lo lanzo.
-- Requiere 01..04 ejecutados.
-- =====================================================================
SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100
COLUMN nombre FORMAT A22
COLUMN texto FORMAT A25
COLUMN ciudad FORMAT A12
COLUMN descripcion FORMAT A20

PROMPT
PROMPT ================================================================
PROMPT PARTE 1 - RESTRICCIONES ESTRUCTURALES (ejemplos)
PROMPT ================================================================
PROMPT [E1] Puntaje fuera de rango -> espera ORA-02290 ck_resena_puntaje
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (4, 10, 6, 'Excelente', SYSDATE, 'es');
PROMPT [E2] Segunda resena de la misma cuenta al mismo lugar -> espera ORA-00001 pk_resena
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (1, 11, 4, 'Otra', SYSDATE, 'es');
PROMPT [E3] Categoria principal inexistente -> espera ORA-02291 fk_lugar_categoria
INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id)
VALUES (90, 'Sin categoría', 'Calle', '1', 'Montevideo', 'Uruguay', -34.9, -56.1, 'Operativo', 99);
PROMPT [E4] Me gusta a la propia resena -> espera ORA-02290 ck_gusto_no_propia
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (1, 1, 11, SYSDATE);
PROMPT [E5] Cierre anterior a la apertura -> espera ORA-02290 ck_horario_rango
INSERT INTO horario (lugar_id, dia, apertura, cierre) VALUES (11, 3, 1800, 1700);
PROMPT [E6] Lugar contenido en si mismo -> espera ORA-02290 ck_lugar_no_contiene_a_si
UPDATE lugar SET contenedor_id = 12 WHERE id = 12;
PROMPT [E7] RUT con 11 digitos -> espera ORA-02290 ck_propietaria_rut
INSERT INTO propietaria (cuenta_id, razon_social, rut, verificada, metodo) VALUES (5, 'Luis SA', 21000000001, SYSDATE - 1, 'Video');
PROMPT [E8] Metodo de verificacion invalido -> espera ORA-02290 ck_propietaria_metodo
INSERT INTO propietaria (cuenta_id, razon_social, rut, verificada, metodo) VALUES (5, 'Luis SA', 210000000099, SYSDATE - 1, 'Correo');

PROMPT
PROMPT ================================================================
PROMPT PARTE 1 - RESTRICCIONES NO ESTRUCTURALES (triggers)
PROMPT ================================================================
PROMPT [T01] Alta de cuenta futura -> espera ORA-20001
INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado) VALUES (40, 'x@example.org', 'X', 'Uruguay', 'es', SYSDATE + 1, 'Activa');
PROMPT [T02] Ingreso de guia futuro -> espera ORA-20002
INSERT INTO guia (cuenta_id, ingreso, nivel) VALUES (4, SYSDATE + 1, 1);
PROMPT [T03] Verificacion de propietaria futura -> espera ORA-20003
INSERT INTO propietaria (cuenta_id, razon_social, rut, verificada, metodo) VALUES (5, 'Luis SA', 210000000099, SYSDATE + 1, 'Video');
PROMPT [T04] Ciclo de contencion 10 -> 15 -> 11 -> 10 (trigger de sentencia) -> espera ORA-20004
UPDATE lugar SET contenedor_id = 15 WHERE id = 10;
PROMPT [T05] Principal igual a una secundaria (cambio en lugar) -> espera ORA-20005
UPDATE lugar SET categoria_id = 1 WHERE id = 11;
PROMPT [T06] Secundaria igual a la principal (alta en secundaria) -> espera ORA-20006
INSERT INTO secundaria (lugar_id, categoria_id) VALUES (11, 3);
PROMPT [T07] Horario de un lugar cerrado temporalmente -> espera ORA-20007
INSERT INTO horario (lugar_id, dia, apertura, cierre) VALUES (16, 1, 900, 1200);
PROMPT [T08] Turno 11:00-13:00 superpuesto con 08:00-12:00 (trigger de sentencia) -> espera ORA-20008
INSERT INTO horario (lugar_id, dia, apertura, cierre) VALUES (11, 1, 1100, 1300);
PROMPT [T08-OK] Turno 12:00-14:00 contiguo (no se superpone) -> se acepta y luego se borra
INSERT INTO horario (lugar_id, dia, apertura, cierre) VALUES (11, 1, 1200, 1400);
DELETE FROM horario WHERE lugar_id = 11 AND dia = 1 AND apertura = 1200;
PROMPT [T09] Administradora suspendida -> espera ORA-20009
INSERT INTO administracion (lugar_id, propietaria_id, desde) VALUES (12, 7, SYSDATE - 1);
PROMPT [T10] Administracion anterior a la verificacion -> espera ORA-20010
INSERT INTO administracion (lugar_id, propietaria_id, desde) VALUES (12, 3, SYSDATE - 200);
PROMPT [T11] Administracion con inicio futuro -> espera ORA-20011
INSERT INTO administracion (lugar_id, propietaria_id, desde) VALUES (12, 3, SYSDATE + 1);
PROMPT [T12] Foto subida por cuenta suspendida -> espera ORA-20012
INSERT INTO foto (lugar_id, numero, autor, toma, subida) VALUES (12, 2, 7, SYSDATE - 1, SYSDATE);
PROMPT [T13] Foto con fecha de subida futura -> espera ORA-20013
INSERT INTO foto (lugar_id, numero, autor, toma, subida) VALUES (12, 2, 1, SYSDATE, SYSDATE + 1);
PROMPT [T14] Resena de cuenta suspendida -> espera ORA-20014
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (7, 12, 3, 'Texto', SYSDATE, 'es');
PROMPT [T15] Resena de lugar cerrado definitivamente -> espera ORA-20015
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (4, 14, 3, 'Texto', SYSDATE, 'es');
PROMPT [T16] Resena con fecha futura -> espera ORA-20016
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (4, 12, 3, 'Texto', SYSDATE + 1, 'es');
PROMPT [T17] Sexta resena del dia por INSERT directo (trigger de sentencia) -> 5 aceptadas, la 6.a espera ORA-20017
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (4, 10, 4, 'Uno', SYSDATE, 'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (4, 11, 4, 'Dos', SYSDATE, 'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (4, 12, 4, 'Tres', SYSDATE, 'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (4, 13, 4, 'Cuatro', SYSDATE, 'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (4, 15, 4, 'Cinco', SYSDATE, 'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (4, 16, 4, 'Seis', SYSDATE, 'es');
PROMPT [T17] Se deshacen las cinco resenas de prueba (ROLLBACK al estado de 04_datos_prueba)
ROLLBACK;
PROMPT [T18] Me gusta de cuenta suspendida -> espera ORA-20018
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (7, 1, 12, SYSDATE);
PROMPT [T19] Me gusta anterior a la resena -> espera ORA-20019
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (5, 1, 12, SYSDATE - 10);
PROMPT [T20] Me gusta con fecha futura -> espera ORA-20020
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (5, 1, 12, SYSDATE + 1);
PROMPT [T21] Respuesta de propietaria suspendida -> espera ORA-20021
INSERT INTO respuesta (id, autor, lugar_id, propietaria_id, texto, fecha) VALUES (seq_respuesta.NEXTVAL, 5, 10, 7, 'Hola', SYSDATE);
PROMPT [T22] Respuesta de quien no administra el lugar -> espera ORA-20022
INSERT INTO respuesta (id, autor, lugar_id, propietaria_id, texto, fecha) VALUES (seq_respuesta.NEXTVAL, 1, 12, 3, 'Hola', SYSDATE);
PROMPT [T23] Respuesta anterior a la resena -> espera ORA-20023
INSERT INTO respuesta (id, autor, lugar_id, propietaria_id, texto, fecha) VALUES (seq_respuesta.NEXTVAL, 5, 10, 2, 'Hola', SYSDATE - 10);
PROMPT [T24] Respuesta con fecha futura -> espera ORA-20024
INSERT INTO respuesta (id, autor, lugar_id, propietaria_id, texto, fecha) VALUES (seq_respuesta.NEXTVAL, 5, 10, 2, 'Hola', SYSDATE + 1);

PROMPT [V1] Vista horario_publicado: solo horarios de lugares operativos
SELECT * FROM horario_publicado ORDER BY lugar_id, dia, apertura;

PROMPT
PROMPT ================================================================
PROMPT PARTE 2 - SERVICIOS
PROMPT ================================================================
PROMPT ===== 2.1 sp_crear_lugar =====
PROMPT [2.1-OK] Lugar con contenedor, propietaria, telefono y sitio
DECLARE
    v_id lugar.id%TYPE;
BEGIN
    sp_crear_lugar('Heladería Plaza', '18 de Julio', '1000', 'Montevideo', 'Uruguay', -34.906, -56.185,
                   'Operativo', 3, 10, 8, '24005555', 'https://heladeria.example.org', v_id);
    DBMS_OUTPUT.PUT_LINE('Id devuelto: ' || v_id);
END;
/
PROMPT [2.1-OK] Lugar solo con los datos obligatorios
DECLARE
    v_id lugar.id%TYPE;
BEGIN
    sp_crear_lugar('Plaza Independencia', 'Plaza Independencia', 's/n', 'Montevideo', 'Uruguay', -34.9067, -56.1990,
                   'Operativo', 2, NULL, NULL, NULL, NULL, v_id);
END;
/
SELECT l.id, l.nombre, l.contenedor_id, a.propietaria_id, TO_CHAR(a.desde, 'DD/MM/YYYY') AS desde
FROM lugar l LEFT JOIN administracion a ON a.lugar_id = l.id
WHERE l.id >= 100 ORDER BY l.id;

PROMPT [2.1-E] Nombre nulo -> espera ORA-20101
DECLARE v_id lugar.id%TYPE; BEGIN
    sp_crear_lugar(NULL, 'Calle', '1', 'Montevideo', 'Uruguay', -34.9, -56.1, 'Operativo', 1, NULL, NULL, NULL, NULL, v_id);
END;
/
PROMPT [2.1-E] Estado invalido -> espera ORA-20102
DECLARE v_id lugar.id%TYPE; BEGIN
    sp_crear_lugar('Nuevo', 'Calle', '1', 'Montevideo', 'Uruguay', -34.9, -56.1, 'Abierto', 1, NULL, NULL, NULL, NULL, v_id);
END;
/
PROMPT [2.1-E] Latitud 95 -> espera ORA-20103
DECLARE v_id lugar.id%TYPE; BEGIN
    sp_crear_lugar('Nuevo', 'Calle', '1', 'Montevideo', 'Uruguay', 95, -56.1, 'Operativo', 1, NULL, NULL, NULL, NULL, v_id);
END;
/
PROMPT [2.1-E] Categoria inexistente -> espera ORA-20104
DECLARE v_id lugar.id%TYPE; BEGIN
    sp_crear_lugar('Nuevo', 'Calle', '1', 'Montevideo', 'Uruguay', -34.9, -56.1, 'Operativo', 99, NULL, NULL, NULL, NULL, v_id);
END;
/
PROMPT [2.1-E] Contenedor inexistente -> espera ORA-20105
DECLARE v_id lugar.id%TYPE; BEGIN
    sp_crear_lugar('Nuevo', 'Calle', '1', 'Montevideo', 'Uruguay', -34.9, -56.1, 'Operativo', 1, 999, NULL, NULL, NULL, v_id);
END;
/
PROMPT [2.1-E] La cuenta 4 no es propietaria -> espera ORA-20106
DECLARE v_id lugar.id%TYPE; BEGIN
    sp_crear_lugar('Nuevo', 'Calle', '1', 'Montevideo', 'Uruguay', -34.9, -56.1, 'Operativo', 1, NULL, 4, NULL, NULL, v_id);
END;
/
PROMPT [2.1-E] Propietaria suspendida (7) -> espera ORA-20107
DECLARE v_id lugar.id%TYPE; BEGIN
    sp_crear_lugar('Nuevo', 'Calle', '1', 'Montevideo', 'Uruguay', -34.9, -56.1, 'Operativo', 1, NULL, 7, NULL, NULL, v_id);
END;
/

PROMPT ===== 2.2 sp_transferir_titularidad =====
PROMPT [2.2-OK] Cafe Sur (11) pasa de Bruno (2) a Ines (3)
EXEC sp_transferir_titularidad(11, 2, 3);
SELECT lugar_id, propietaria_id, TO_CHAR(desde, 'DD/MM/YYYY') AS desde FROM administracion WHERE lugar_id = 11;
PROMPT [2.2-OK] La respuesta ya publicada conserva a Bruno (2) como autor
SELECT id, autor, lugar_id, propietaria_id, texto FROM respuesta WHERE lugar_id = 11;
PROMPT [2.2-E] Parametro nulo -> espera ORA-20201
EXEC sp_transferir_titularidad(NULL, 2, 3);
PROMPT [2.2-E] Lugar inexistente -> espera ORA-20202
EXEC sp_transferir_titularidad(999, 2, 3);
PROMPT [2.2-E] Bruno ya no administra el lugar 11 -> espera ORA-20203
EXEC sp_transferir_titularidad(11, 2, 3);
PROMPT [2.2-E] Origen y destino iguales -> espera ORA-20204
EXEC sp_transferir_titularidad(13, 3, 3);
PROMPT [2.2-E] Destino no es propietaria (4) -> espera ORA-20205
EXEC sp_transferir_titularidad(13, 3, 4);
PROMPT [2.2-E] Destino suspendido (7) -> espera ORA-20207
EXEC sp_transferir_titularidad(13, 3, 7);

PROMPT ===== 2.3 sp_subir_foto =====
PROMPT [2.3-OK] Segunda foto del lugar 11, segunda del 12 y primera del 100 (numeracion por lugar)
PROMPT         Ana (guia) sube dos fotos: sus puntos pasan de 7 a 9
DECLARE
    v_num foto.numero%TYPE;
BEGIN
    sp_subir_foto(11, 1, SYSDATE - 1, 'Barra', v_num);
    sp_subir_foto(12, 1, SYSDATE, NULL, v_num);
    sp_subir_foto(100, 4, SYSDATE, 'Vidriera', v_num);
END;
/
SELECT puntos AS puntos_ana FROM guia WHERE cuenta_id = 1;
SELECT lugar_id, numero, autor, descripcion FROM foto ORDER BY lugar_id, numero;
PROMPT [2.3-E] Fecha de toma nula -> espera ORA-20301
DECLARE v_num foto.numero%TYPE; BEGIN sp_subir_foto(11, 1, NULL, NULL, v_num); END;
/
PROMPT [2.3-E] Cuenta inexistente -> espera ORA-20302
DECLARE v_num foto.numero%TYPE; BEGIN sp_subir_foto(11, 999, SYSDATE, NULL, v_num); END;
/
PROMPT [2.3-E] Cuenta suspendida (7) -> espera ORA-20303
DECLARE v_num foto.numero%TYPE; BEGIN sp_subir_foto(11, 7, SYSDATE, NULL, v_num); END;
/
PROMPT [2.3-E] Lugar inexistente -> espera ORA-20304
DECLARE v_num foto.numero%TYPE; BEGIN sp_subir_foto(999, 1, SYSDATE, NULL, v_num); END;
/
PROMPT [2.3-E] Fecha de toma futura -> espera ORA-20305
DECLARE v_num foto.numero%TYPE; BEGIN sp_subir_foto(11, 1, SYSDATE + 1, NULL, v_num); END;
/

PROMPT ===== 2.5 sp_publicar_resena =====
PROMPT [2.5-OK] Resena nueva de Luz (4) sobre Cafe Sur (11): media (5+1+4)/3
DECLARE
    v_media lugar.puntuacion%TYPE;
BEGIN
    sp_publicar_resena(4, 11, 4, 'Rico y rápido', 'es', v_media);
    DBMS_OUTPUT.PUT_LINE('Media devuelta (OUT): ' || v_media);
END;
/
PROMPT [2.5-OK] Ana (1) reemplaza su resena de 11: pierde 3 me gusta (9 -> 6 puntos) y la respuesta; media (2+1+4)/3
SELECT puntos AS puntos_ana_antes FROM guia WHERE cuenta_id = 1;
DECLARE
    v_media lugar.puntuacion%TYPE;
BEGIN
    sp_publicar_resena(1, 11, 2, 'Bajó la calidad', 'es', v_media);
    DBMS_OUTPUT.PUT_LINE('Media devuelta (OUT): ' || v_media);
END;
/
SELECT (SELECT COUNT(*) FROM gusto WHERE autor = 1 AND lugar_id = 11) AS gustos_resena,
       (SELECT COUNT(*) FROM respuesta WHERE autor = 1 AND lugar_id = 11) AS respuestas,
       (SELECT puntos FROM guia WHERE cuenta_id = 1) AS puntos_ana_despues
FROM dual;
PROMPT [2.5-E] Texto nulo -> espera ORA-20501
DECLARE v_media lugar.puntuacion%TYPE; BEGIN sp_publicar_resena(4, 12, 3, NULL, 'es', v_media); END;
/
PROMPT [2.5-E] Cuenta inexistente -> espera ORA-20502
DECLARE v_media lugar.puntuacion%TYPE; BEGIN sp_publicar_resena(999, 12, 3, 'Texto', 'es', v_media); END;
/
PROMPT [2.5-E] Cuenta suspendida (7) -> espera ORA-20503
DECLARE v_media lugar.puntuacion%TYPE; BEGIN sp_publicar_resena(7, 12, 3, 'Texto', 'es', v_media); END;
/
PROMPT [2.5-E] Lugar inexistente -> espera ORA-20504
DECLARE v_media lugar.puntuacion%TYPE; BEGIN sp_publicar_resena(4, 999, 3, 'Texto', 'es', v_media); END;
/
PROMPT [2.5-E] Lugar cerrado definitivamente (14) -> espera ORA-20505
DECLARE v_media lugar.puntuacion%TYPE; BEGIN sp_publicar_resena(4, 14, 3, 'Texto', 'es', v_media); END;
/
PROMPT [2.5-E] Puntaje 6 -> espera ORA-20506
DECLARE v_media lugar.puntuacion%TYPE; BEGIN sp_publicar_resena(4, 12, 6, 'Texto', 'es', v_media); END;
/
PROMPT [2.5-OK] Luz completa cinco resenas hoy (11 ya publicada + 10, 12, 13, 15)
DECLARE
    v_media lugar.puntuacion%TYPE;
BEGIN
    sp_publicar_resena(4, 10, 5, 'Linda galería', 'es', v_media);
    sp_publicar_resena(4, 12, 3, 'Mucha gente', 'es', v_media);
    sp_publicar_resena(4, 13, 4, 'Buena comida', 'es', v_media);
    sp_publicar_resena(4, 15, 4, 'Práctico', 'es', v_media);
END;
/
PROMPT [2.5-E] Sexta resena del dia de Luz -> espera ORA-20507
DECLARE v_media lugar.puntuacion%TYPE; BEGIN sp_publicar_resena(4, 16, 4, 'Seis', 'es', v_media); END;
/

PROMPT ===== 2.6 sp_responder_resena =====
PROMPT [2.6-OK] Ines (3), nueva titular de 11, responde la resena de Bruno (2)
DECLARE
    v_id respuesta.id%TYPE;
BEGIN
    sp_responder_resena(3, 2, 11, 'Gracias por su visita', v_id);
END;
/
PROMPT [2.6-E] Texto nulo -> espera ORA-20601
DECLARE v_id respuesta.id%TYPE; BEGIN sp_responder_resena(3, 2, 11, NULL, v_id); END;
/
PROMPT [2.6-E] Resena inexistente (Luis no reseno 11) -> espera ORA-20602
DECLARE v_id respuesta.id%TYPE; BEGIN sp_responder_resena(3, 5, 11, 'Hola', v_id); END;
/
PROMPT [2.6-E] Cuenta inexistente -> espera ORA-20603
DECLARE v_id respuesta.id%TYPE; BEGIN sp_responder_resena(999, 4, 11, 'Hola', v_id); END;
/
PROMPT [2.6-E] Cuenta suspendida (7) -> espera ORA-20604
DECLARE v_id respuesta.id%TYPE; BEGIN sp_responder_resena(7, 5, 10, 'Hola', v_id); END;
/
PROMPT [2.6-E] Bruno (2) ya no administra 11 -> espera ORA-20605
DECLARE v_id respuesta.id%TYPE; BEGIN sp_responder_resena(2, 4, 11, 'Hola', v_id); END;
/
PROMPT [2.6-E] La resena (2, 11) ya tiene respuesta -> espera ORA-20606
DECLARE v_id respuesta.id%TYPE; BEGIN sp_responder_resena(3, 2, 11, 'Otra vez', v_id); END;
/
PROMPT [2.6-E] Respuesta en el mismo instante de la publicacion -> espera ORA-20607
PROMPT        (el bloque falla completo: tambien se deshace la resena de Rosa)
DECLARE
    v_media lugar.puntuacion%TYPE;
    v_id    respuesta.id%TYPE;
BEGIN
    sp_publicar_resena(6, 13, 5, 'Excelente', 'pt', v_media);
    sp_responder_resena(3, 6, 13, 'Obrigado', v_id);
END;
/
SELECT COUNT(*) AS resenas_rosa_en_13 FROM resena WHERE autor = 6 AND lugar_id = 13;

PROMPT ===== 2.7 sp_dar_me_gusta =====
PROMPT [2.7-OK] Luis (5) da me gusta a la resena de Ana (guia) sobre 12: suma 1 punto (6 -> 7)
EXEC sp_dar_me_gusta(5, 1, 12);
PROMPT [2.7-OK] Ana (1) da me gusta a la resena de Luis (no es guia): no suma puntos
EXEC sp_dar_me_gusta(1, 5, 10);
PROMPT [2.7-E] Parametro nulo -> espera ORA-20701
EXEC sp_dar_me_gusta(NULL, 1, 12);
PROMPT [2.7-E] Cuenta inexistente -> espera ORA-20702
EXEC sp_dar_me_gusta(999, 1, 12);
PROMPT [2.7-E] Cuenta suspendida (7) -> espera ORA-20703
EXEC sp_dar_me_gusta(7, 1, 12);
PROMPT [2.7-E] Resena inexistente -> espera ORA-20704
EXEC sp_dar_me_gusta(5, 1, 14);
PROMPT [2.7-E] Me gusta a la propia resena -> espera ORA-20705
EXEC sp_dar_me_gusta(1, 1, 12);
PROMPT [2.7-E] Me gusta repetido -> espera ORA-20706
EXEC sp_dar_me_gusta(5, 1, 12);

PROMPT ===== 2.8 sp_ranking_guias =====
PROMPT [2.8-OK] Montevideo, todas las categorias (el me gusta de hace 31 dias no cuenta)
EXEC sp_ranking_guias('Montevideo');
PROMPT [2.8-OK] Montevideo, categoria 3 (Cafeteria)
EXEC sp_ranking_guias('Montevideo', 3);
PROMPT [2.8-OK] Maldonado: 12 guias con 1 me gusta, se listan 10 (desempate por nombre)
EXEC sp_ranking_guias('Maldonado');
PROMPT [2.8-OK] Ciudad sin me gusta
EXEC sp_ranking_guias('Salto');
PROMPT [2.8-E] Ciudad nula -> espera ORA-20801
EXEC sp_ranking_guias(NULL);
PROMPT [2.8-E] Categoria inexistente -> espera ORA-20802
EXEC sp_ranking_guias('Montevideo', 99);

PROMPT ===== 2.4 sp_suspender_cuenta =====
PROMPT [2.4] Puntuaciones antes de suspender a Bruno (2)
SELECT id, nombre, puntuacion FROM lugar WHERE id IN (11, 13) ORDER BY id;
PROMPT [2.4-OK] Suspender a Bruno: se recalculan 11 y 13
EXEC sp_suspender_cuenta(2);
SELECT id, nombre, puntuacion FROM lugar WHERE id IN (11, 13) ORDER BY id;
PROMPT [2.4-OK] Las resenas de Bruno se conservan
SELECT COUNT(*) AS resenas_bruno FROM resena WHERE autor = 2;
PROMPT [2.4-OK] El ranking ya no incluye a Bruno (guia suspendido)
EXEC sp_ranking_guias('Montevideo');
EXEC sp_ranking_guias('Maldonado');
PROMPT [2.2-E] Transferir desde una cuenta suspendida (Bruno, lugar 10) -> espera ORA-20206
EXEC sp_transferir_titularidad(10, 2, 3);
PROMPT [2.4-E] Parametro nulo -> espera ORA-20401
EXEC sp_suspender_cuenta(NULL);
PROMPT [2.4-E] Cuenta inexistente -> espera ORA-20402
EXEC sp_suspender_cuenta(999);
PROMPT [2.4-E] Cuenta ya suspendida -> espera ORA-20403
EXEC sp_suspender_cuenta(2);

PROMPT
PROMPT [PTS] Puntos almacenados vs formula (resenas vigentes + fotos + me gusta recibidos)
SELECT g.cuenta_id, c.nombre, g.puntos,
       (SELECT COUNT(*) FROM resena r WHERE r.autor = g.cuenta_id)
     + (SELECT COUNT(*) FROM foto f WHERE f.autor = g.cuenta_id)
     + (SELECT COUNT(*) FROM gusto m WHERE m.autor = g.cuenta_id) AS formula
FROM guia g JOIN cuenta c ON c.id = g.cuenta_id
WHERE g.cuenta_id < 20
ORDER BY g.cuenta_id;
SELECT COUNT(*) AS guias_con_diferencia
FROM guia g
WHERE g.puntos <> (SELECT COUNT(*) FROM resena r WHERE r.autor = g.cuenta_id)
                + (SELECT COUNT(*) FROM foto f WHERE f.autor = g.cuenta_id)
                + (SELECT COUNT(*) FROM gusto m WHERE m.autor = g.cuenta_id);

COMMIT;

PROMPT
PROMPT ================================================================
PROMPT DEMOSTRACION: por que un trigger de fila no sirve (tabla mutante)
PROMPT [DEMO] Trigger de fila que cuenta resenas del mismo autor -> espera ORA-04091
PROMPT ================================================================
CREATE OR REPLACE TRIGGER trg_demo_mutante
BEFORE UPDATE ON resena
FOR EACH ROW
DECLARE
    v_cant NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cant
    FROM resena
    WHERE autor = :NEW.autor
      AND TRUNC(publicada) = TRUNC(:NEW.publicada);
END;
/
UPDATE resena SET texto = texto WHERE autor = 5;
DROP TRIGGER trg_demo_mutante;
