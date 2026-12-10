-- =====================================================================
-- 04_datos_prueba.sql: datos de prueba (Parte 1.d)
-- Se cargan DESPUES de crear los triggers, para que tambien se validen.
-- Las fechas son relativas a SYSDATE: el ranking de 30 dias y los controles
-- de fechas futuras funcionan cualquier dia que se ejecute el script.
-- Las ciudades y coordenadas se reutilizan en los datos de MongoDB.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Cuentas. Roles: 1 Ana guia; 2 Bruno guia y propietaria; 3 Ines
-- propietaria; 4 Luz, 5 Luis, 6 Rosa sin rol; 7 Marta propietaria
-- (luego SUSPENDIDA); 8 Pablo propietaria.
-- ---------------------------------------------------------------------
INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado) VALUES (1, 'ana@example.org',   'Ana',   'Uruguay', 'es', SYSDATE - 365, 'Activa');
INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado) VALUES (2, 'bruno@example.org', 'Bruno', 'Uruguay', 'es', SYSDATE - 365, 'Activa');
INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado) VALUES (3, 'ines@example.org',  'Inés',  'Uruguay', 'es', SYSDATE - 300, 'Activa');
INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado) VALUES (4, 'luz@example.org',   'Luz',   'Uruguay', 'es', SYSDATE - 200, 'Activa');
INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado) VALUES (5, 'luis@example.org',  'Luis',  'Argentina', 'es', SYSDATE - 150, 'Activa');
INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado) VALUES (6, 'rosa@example.org',  'Rosa',  'Brasil',  'pt', SYSDATE - 120, 'Activa');
INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado) VALUES (7, 'marta@example.org', 'Marta', 'Uruguay', 'es', SYSDATE - 400, 'Activa');
INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado) VALUES (8, 'pablo@example.org', 'Pablo', 'Uruguay', 'en', SYSDATE - 100, 'Activa');

INSERT INTO telefono_cuenta (cuenta_id, telefono) VALUES (1, '099111222');
INSERT INTO telefono_cuenta (cuenta_id, telefono) VALUES (1, '24001122');
INSERT INTO telefono_cuenta (cuenta_id, telefono) VALUES (2, '098333444');

INSERT INTO guia (cuenta_id, ingreso, nivel) VALUES (1, SYSDATE - 200, 4);
INSERT INTO guia (cuenta_id, ingreso, nivel) VALUES (2, SYSDATE - 100, 2);

INSERT INTO propietaria (cuenta_id, razon_social, rut, verificada, metodo) VALUES (2, 'Bruno SAS',      210000000012, SYSDATE - 100, 'Postal');
INSERT INTO propietaria (cuenta_id, razon_social, rut, verificada, metodo) VALUES (3, 'Inés SAS',       210000000013, SYSDATE - 90,  'Video');
INSERT INTO propietaria (cuenta_id, razon_social, rut, verificada, metodo) VALUES (7, 'Marta Ltda',     210000000014, SYSDATE - 300, 'Telefónico');
INSERT INTO propietaria (cuenta_id, razon_social, rut, verificada, metodo) VALUES (8, 'Pablo Gastro',   210000000015, SYSDATE - 60,  'Telefónico');

-- ---------------------------------------------------------------------
-- Categorias y lugares (jerarquia: 15 Kiosco dentro de 11 Cafe Sur,
-- dentro de 10 Galeria Centro)
-- ---------------------------------------------------------------------
INSERT INTO categoria (id, nombre, descripcion) VALUES (1, 'Restaurante',      'Gastronomía');
INSERT INTO categoria (id, nombre, descripcion) VALUES (2, 'Centro comercial', 'Locales comerciales');
INSERT INTO categoria (id, nombre, descripcion) VALUES (3, 'Cafetería',        'Café y meriendas');
INSERT INTO categoria (id, nombre, descripcion) VALUES (4, 'Terminal',         'Transporte de pasajeros');
INSERT INTO categoria (id, nombre, descripcion) VALUES (5, 'Bar',              'Bebidas y tapas');

INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id, contenedor_id)
VALUES (10, 'Galería Centro', 'Colonia', '1200', 'Montevideo', 'Uruguay', -34.905000, -56.164000, 'Operativo', 2, NULL);
INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id, contenedor_id)
VALUES (11, 'Café Sur', 'Colonia', '1200', 'Montevideo', 'Uruguay', -34.905000, -56.164000, 'Operativo', 3, 10);
INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id, contenedor_id)
VALUES (12, 'Terminal Puerto', 'Rambla 25 de Agosto', '100', 'Montevideo', 'Uruguay', -34.900000, -56.200000, 'Operativo', 4, NULL);
INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id, contenedor_id)
VALUES (13, 'Parador Este', 'Rambla Lorenzo Batlle', '12', 'Maldonado', 'Uruguay', -34.910000, -54.950000, 'Operativo', 1, NULL);
INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id, contenedor_id)
VALUES (14, 'Local anterior', 'Soriano', '90', 'Montevideo', 'Uruguay', -34.910000, -56.170000, 'Cerrado definitivamente', 1, NULL);
INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id, contenedor_id)
VALUES (15, 'Kiosco Galería', 'Colonia', '1200', 'Montevideo', 'Uruguay', -34.905000, -56.164000, 'Operativo', 5, 11);
INSERT INTO lugar (id, nombre, calle, numero, ciudad, pais, latitud, longitud, estado, categoria_id, contenedor_id)
VALUES (16, 'Bar Ciudad Vieja', 'Sarandí', '450', 'Montevideo', 'Uruguay', -34.907000, -56.205000, 'Cerrado temporalmente', 5, NULL);

INSERT INTO administracion (lugar_id, propietaria_id, desde) VALUES (10, 2, SYSDATE - 90);
INSERT INTO administracion (lugar_id, propietaria_id, desde) VALUES (11, 2, SYSDATE - 90);
INSERT INTO administracion (lugar_id, propietaria_id, desde) VALUES (13, 3, SYSDATE - 80);
INSERT INTO administracion (lugar_id, propietaria_id, desde) VALUES (16, 8, SYSDATE - 50);

INSERT INTO telefono_lugar (lugar_id, telefono) VALUES (11, '24001111');
INSERT INTO telefono_lugar (lugar_id, telefono) VALUES (11, '24001112');
INSERT INTO web_lugar (lugar_id, sitio) VALUES (11, 'https://cafesur.example.org');
INSERT INTO web_lugar (lugar_id, sitio) VALUES (10, 'https://galeriacentro.example.org');

INSERT INTO secundaria (lugar_id, categoria_id) VALUES (11, 1);
INSERT INTO secundaria (lugar_id, categoria_id) VALUES (13, 5);

-- Dos turnos el lunes (sin solaparse) y uno el martes.
INSERT INTO horario (lugar_id, dia, apertura, cierre) VALUES (11, 1, 800, 1200);
INSERT INTO horario (lugar_id, dia, apertura, cierre) VALUES (11, 1, 1500, 2000);
INSERT INTO horario (lugar_id, dia, apertura, cierre) VALUES (11, 2, 800, 1800);
INSERT INTO horario (lugar_id, dia, apertura, cierre) VALUES (10, 1, 900, 2100);

-- ---------------------------------------------------------------------
-- Fotos, resenas, me gusta y respuestas (fechas pasadas)
-- ---------------------------------------------------------------------
INSERT INTO foto (lugar_id, numero, autor, toma, subida, descripcion) VALUES (11, 1, 1, SYSDATE - 41, SYSDATE - 40, 'Entrada');
INSERT INTO foto (lugar_id, numero, autor, toma, subida, descripcion) VALUES (12, 1, 2, SYSDATE - 10, SYSDATE - 10, NULL);

INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (1, 11, 5, 'Muy buen café',  SYSDATE - 40, 'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (2, 11, 1, 'Mala atención', SYSDATE - 35, 'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (2, 13, 2, 'Caro para lo que es',   SYSDATE - 8,  'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (1, 12, 4, 'Acceso claro',   SYSDATE - 2,  'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (5, 10, 4, 'Mucha variedad', SYSDATE - 3,  'es');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (6, 12, 2, 'Muito cheio',    SYSDATE - 3,  'pt');
INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma) VALUES (7, 10, 1, 'Mala experiencia', SYSDATE - 390, 'es');

-- Marta (7) fue suspendida despues de resenar: su resena se conserva pero
-- no computa en la puntuacion de Galeria Centro.
UPDATE cuenta SET estado = 'Suspendida' WHERE id = 7;

-- Me gusta: uno de hace 31 dias (fuera del ranking) y uno en Maldonado.
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (3, 1, 11, SYSDATE - 31);
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (4, 1, 11, SYSDATE - 5);
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (5, 1, 11, SYSDATE - 1);
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (6, 2, 11, SYSDATE - 4);
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (3, 2, 13, SYSDATE - 2);
INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (4, 1, 12, SYSDATE - 1/24);

INSERT INTO respuesta (id, autor, lugar_id, propietaria_id, texto, fecha)
VALUES (seq_respuesta.NEXTVAL, 1, 11, 2, 'Gracias por visitarnos', SYSDATE - 39);

-- ---------------------------------------------------------------------
-- Once guias en Maldonado con un me gusta cada uno: el ranking debe cortar
-- en 10 (desempate por nombre). Patron de carga con FOR del Lab 6.
-- ---------------------------------------------------------------------
BEGIN
    FOR i IN 20..30 LOOP
        INSERT INTO cuenta (id, correo, nombre, pais, idioma, alta, estado)
        VALUES (i, 'guia' || i || '@example.org', 'Guía ' || i, 'Uruguay', 'es', SYSDATE - 60, 'Activa');
        INSERT INTO guia (cuenta_id, ingreso, nivel) VALUES (i, SYSDATE - 30, 1);
        INSERT INTO resena (autor, lugar_id, puntaje, texto, publicada, idioma)
        VALUES (i, 13, 4, 'Prueba top diez', SYSDATE - 2, 'es');
        INSERT INTO gusto (cuenta_id, autor, lugar_id, fecha) VALUES (5, i, 13, SYSDATE - 1);
    END LOOP;
END;
/

-- ---------------------------------------------------------------------
-- Inicializacion de los datos derivados de la carga inicial. Desde aqui los
-- mantienen los servicios (2.4, 2.5 y 2.7).
-- ---------------------------------------------------------------------
UPDATE lugar l
SET puntuacion = (SELECT ROUND(AVG(r.puntaje), 2)
                  FROM resena r
                  JOIN cuenta c ON c.id = r.autor
                  WHERE r.lugar_id = l.id
                    AND c.estado = 'Activa');

UPDATE guia g
SET puntos = (SELECT COUNT(*) FROM resena r WHERE r.autor = g.cuenta_id)
           + (SELECT COUNT(*) FROM foto f WHERE f.autor = g.cuenta_id)
           + (SELECT COUNT(*) FROM gusto m WHERE m.autor = g.cuenta_id);

COMMIT;
