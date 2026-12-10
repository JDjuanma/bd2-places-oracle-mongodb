-- =====================================================================
-- Obligatorio BD2 - Google Maps (parte colaborativa)
-- 01_estructura.sql: tablas, restricciones estructurales, secuencias y vistas
-- DBMS: Oracle (sintaxis compatible con 18c / 19c / 21c XE)
-- Las columnas de texto usan semantica CHAR (VARCHAR2(n CHAR)): el largo se
-- mide en caracteres y no en bytes, por lo que los literales con tilde
-- ('Telefónico') entran sin importar el juego de caracteres del cliente.
-- =====================================================================
-- Los DROP van en orden inverso de dependencias. En la primera ejecucion
-- sobre un esquema vacio dan ORA-00942 / ORA-02289 / ORA-04043 (objeto
-- inexistente); es esperable y no afecta el resto del script.

DROP VIEW horario_publicado;
DROP TABLE respuesta CASCADE CONSTRAINTS PURGE;
DROP TABLE gusto CASCADE CONSTRAINTS PURGE;
DROP TABLE resena CASCADE CONSTRAINTS PURGE;
DROP TABLE foto CASCADE CONSTRAINTS PURGE;
DROP TABLE horario CASCADE CONSTRAINTS PURGE;
DROP TABLE secundaria CASCADE CONSTRAINTS PURGE;
DROP TABLE web_lugar CASCADE CONSTRAINTS PURGE;
DROP TABLE telefono_lugar CASCADE CONSTRAINTS PURGE;
DROP TABLE administracion CASCADE CONSTRAINTS PURGE;
DROP TABLE lugar CASCADE CONSTRAINTS PURGE;
DROP TABLE categoria CASCADE CONSTRAINTS PURGE;
DROP TABLE propietaria CASCADE CONSTRAINTS PURGE;
DROP TABLE guia CASCADE CONSTRAINTS PURGE;
DROP TABLE telefono_cuenta CASCADE CONSTRAINTS PURGE;
DROP TABLE cuenta CASCADE CONSTRAINTS PURGE;
DROP SEQUENCE seq_lugar;
DROP SEQUENCE seq_respuesta;
-- Vacia la papelera (objetos BIN$ de ejecuciones anteriores).
PURGE RECYCLEBIN;

-- ---------------------------------------------------------------------
-- Cuentas y roles (supertipo cuenta, subtipos guia y propietaria)
-- ---------------------------------------------------------------------
CREATE TABLE cuenta (
    id      NUMBER(10)    CONSTRAINT pk_cuenta PRIMARY KEY,
    correo  VARCHAR2(100 CHAR) NOT NULL CONSTRAINT uq_cuenta_correo UNIQUE,
    nombre  VARCHAR2(60 CHAR)  NOT NULL,
    pais    VARCHAR2(40 CHAR)  NOT NULL,
    idioma  VARCHAR2(30 CHAR)  NOT NULL,
    alta    DATE          DEFAULT SYSDATE NOT NULL,
    estado  VARCHAR2(10 CHAR)  DEFAULT 'Activa' NOT NULL
        CONSTRAINT ck_cuenta_estado CHECK (estado IN ('Activa', 'Suspendida'))
);

CREATE TABLE telefono_cuenta (
    cuenta_id NUMBER(10)   NOT NULL,
    telefono  VARCHAR2(20 CHAR) NOT NULL,
    CONSTRAINT pk_telefono_cuenta PRIMARY KEY (cuenta_id, telefono),
    CONSTRAINT fk_telcuenta_cuenta FOREIGN KEY (cuenta_id) REFERENCES cuenta (id) ON DELETE CASCADE
);

CREATE TABLE guia (
    cuenta_id NUMBER(10) CONSTRAINT pk_guia PRIMARY KEY
        CONSTRAINT fk_guia_cuenta REFERENCES cuenta (id) ON DELETE CASCADE,
    ingreso   DATE       NOT NULL,
    nivel     NUMBER(1)  NOT NULL CONSTRAINT ck_guia_nivel CHECK (nivel BETWEEN 1 AND 8),
    -- puntos: dato derivado = resenas vigentes + fotos subidas + me gusta recibidos
    puntos    NUMBER(8)  DEFAULT 0 NOT NULL CONSTRAINT ck_guia_puntos CHECK (puntos >= 0)
);

CREATE TABLE propietaria (
    cuenta_id    NUMBER(10)    CONSTRAINT pk_propietaria PRIMARY KEY
        CONSTRAINT fk_propietaria_cuenta REFERENCES cuenta (id),
    razon_social VARCHAR2(100 CHAR) NOT NULL,
    rut          NUMBER(12)    NOT NULL CONSTRAINT uq_propietaria_rut UNIQUE
        CONSTRAINT ck_propietaria_rut CHECK (rut BETWEEN 100000000000 AND 999999999999),
    verificada   DATE          NOT NULL,
    metodo       VARCHAR2(12 CHAR)  NOT NULL
        CONSTRAINT ck_propietaria_metodo CHECK (metodo IN ('Postal', 'Telefónico', 'Video'))
);

-- ---------------------------------------------------------------------
-- Categorias y lugares
-- ---------------------------------------------------------------------
CREATE TABLE categoria (
    id          NUMBER(10)    CONSTRAINT pk_categoria PRIMARY KEY,
    nombre      VARCHAR2(60 CHAR)  NOT NULL CONSTRAINT uq_categoria_nombre UNIQUE,
    descripcion VARCHAR2(200 CHAR) NOT NULL
);

CREATE SEQUENCE seq_lugar START WITH 100 INCREMENT BY 1;

-- puntuacion es un dato derivado: promedio de las resenas de cuentas activas
-- (NULL si no hay). Lo mantienen los servicios 2.4 y 2.5.
CREATE TABLE lugar (
    id            NUMBER(10)    CONSTRAINT pk_lugar PRIMARY KEY,
    nombre        VARCHAR2(100 CHAR) NOT NULL,
    calle         VARCHAR2(100 CHAR) NOT NULL,
    numero        VARCHAR2(10 CHAR)  NOT NULL,
    ciudad        VARCHAR2(60 CHAR)  NOT NULL,
    pais          VARCHAR2(40 CHAR)  NOT NULL,
    latitud       NUMBER(9,6)   NOT NULL CONSTRAINT ck_lugar_latitud CHECK (latitud BETWEEN -90 AND 90),
    longitud      NUMBER(9,6)   NOT NULL CONSTRAINT ck_lugar_longitud CHECK (longitud BETWEEN -180 AND 180),
    estado        VARCHAR2(25 CHAR)  NOT NULL
        CONSTRAINT ck_lugar_estado CHECK (estado IN ('Operativo', 'Cerrado temporalmente', 'Cerrado definitivamente')),
    puntuacion    NUMBER(3,2)   CONSTRAINT ck_lugar_puntuacion CHECK (puntuacion BETWEEN 1 AND 5),
    categoria_id  NUMBER(10)    NOT NULL CONSTRAINT fk_lugar_categoria REFERENCES categoria (id),
    contenedor_id NUMBER(10)    CONSTRAINT fk_lugar_contenedor REFERENCES lugar (id),
    CONSTRAINT ck_lugar_no_contiene_a_si CHECK (contenedor_id <> id)
);

-- Un lugar tiene a lo sumo una propietaria que lo administra (PK = lugar_id).
-- Tabla aparte porque la mayoria de los lugares no tiene administradora.
CREATE TABLE administracion (
    lugar_id       NUMBER(10) CONSTRAINT pk_administracion PRIMARY KEY
        CONSTRAINT fk_admin_lugar REFERENCES lugar (id) ON DELETE CASCADE,
    propietaria_id NUMBER(10) NOT NULL CONSTRAINT fk_admin_propietaria REFERENCES propietaria (cuenta_id),
    desde          DATE       NOT NULL
);

CREATE TABLE telefono_lugar (
    lugar_id NUMBER(10)   NOT NULL,
    telefono VARCHAR2(20 CHAR) NOT NULL,
    CONSTRAINT pk_telefono_lugar PRIMARY KEY (lugar_id, telefono),
    CONSTRAINT fk_tellugar_lugar FOREIGN KEY (lugar_id) REFERENCES lugar (id) ON DELETE CASCADE
);

CREATE TABLE web_lugar (
    lugar_id NUMBER(10)    NOT NULL,
    sitio    VARCHAR2(200 CHAR) NOT NULL,
    CONSTRAINT pk_web_lugar PRIMARY KEY (lugar_id, sitio),
    CONSTRAINT fk_weblugar_lugar FOREIGN KEY (lugar_id) REFERENCES lugar (id) ON DELETE CASCADE
);

CREATE TABLE secundaria (
    lugar_id     NUMBER(10) NOT NULL,
    categoria_id NUMBER(10) NOT NULL,
    CONSTRAINT pk_secundaria PRIMARY KEY (lugar_id, categoria_id),
    CONSTRAINT fk_secundaria_lugar FOREIGN KEY (lugar_id) REFERENCES lugar (id) ON DELETE CASCADE,
    CONSTRAINT fk_secundaria_categoria FOREIGN KEY (categoria_id) REFERENCES categoria (id)
);

-- Horario: entidad debil del lugar. Horas en formato HHMM (ej. 830 = 08:30).
-- Se admiten varios turnos por dia (PK incluye la apertura); que no se
-- solapen lo controla un trigger de sentencia (02_triggers.sql).
CREATE TABLE horario (
    lugar_id NUMBER(10) NOT NULL,
    dia      NUMBER(1)  NOT NULL CONSTRAINT ck_horario_dia CHECK (dia BETWEEN 1 AND 7),
    apertura NUMBER(4)  NOT NULL
        CONSTRAINT ck_horario_apertura CHECK (apertura BETWEEN 0 AND 2359 AND MOD(apertura, 100) < 60),
    cierre   NUMBER(4)  NOT NULL
        CONSTRAINT ck_horario_cierre CHECK (cierre BETWEEN 0 AND 2359 AND MOD(cierre, 100) < 60),
    CONSTRAINT pk_horario PRIMARY KEY (lugar_id, dia, apertura),
    CONSTRAINT fk_horario_lugar FOREIGN KEY (lugar_id) REFERENCES lugar (id) ON DELETE CASCADE,
    CONSTRAINT ck_horario_rango CHECK (cierre > apertura)
);

-- ---------------------------------------------------------------------
-- Contribuciones: fotos, resenas, me gusta y respuestas
-- ---------------------------------------------------------------------
-- La foto referencia a la cuenta (no a la resena): se conserva aunque la
-- cuenta elimine su resena. El numero lo asigna el servicio 2.3.
CREATE TABLE foto (
    lugar_id    NUMBER(10)    NOT NULL,
    numero      NUMBER(6)     NOT NULL CONSTRAINT ck_foto_numero CHECK (numero > 0),
    autor       NUMBER(10)    NOT NULL CONSTRAINT fk_foto_cuenta REFERENCES cuenta (id),
    toma        DATE          NOT NULL,
    subida      DATE          DEFAULT SYSDATE NOT NULL,
    descripcion VARCHAR2(300 CHAR),
    CONSTRAINT pk_foto PRIMARY KEY (lugar_id, numero),
    CONSTRAINT fk_foto_lugar FOREIGN KEY (lugar_id) REFERENCES lugar (id) ON DELETE CASCADE,
    CONSTRAINT ck_foto_fechas CHECK (toma <= subida)
);

-- Una cuenta resena un lugar a lo sumo una vez: PK (autor, lugar_id).
CREATE TABLE resena (
    autor     NUMBER(10)     NOT NULL,
    lugar_id  NUMBER(10)     NOT NULL,
    puntaje   NUMBER(1)      NOT NULL CONSTRAINT ck_resena_puntaje CHECK (puntaje BETWEEN 1 AND 5),
    texto     VARCHAR2(1000 CHAR) NOT NULL,
    publicada DATE           DEFAULT SYSDATE NOT NULL,
    idioma    VARCHAR2(30 CHAR)   NOT NULL,
    CONSTRAINT pk_resena PRIMARY KEY (autor, lugar_id),
    CONSTRAINT fk_resena_cuenta FOREIGN KEY (autor) REFERENCES cuenta (id),
    CONSTRAINT fk_resena_lugar FOREIGN KEY (lugar_id) REFERENCES lugar (id)
);

-- El me gusta recae sobre la resena (autor, lugar), no sobre la cuenta ni el lugar.
CREATE TABLE gusto (
    cuenta_id NUMBER(10) NOT NULL,
    autor     NUMBER(10) NOT NULL,
    lugar_id  NUMBER(10) NOT NULL,
    fecha     DATE       DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_gusto PRIMARY KEY (cuenta_id, autor, lugar_id),
    CONSTRAINT fk_gusto_cuenta FOREIGN KEY (cuenta_id) REFERENCES cuenta (id),
    CONSTRAINT fk_gusto_resena FOREIGN KEY (autor, lugar_id) REFERENCES resena (autor, lugar_id) ON DELETE CASCADE,
    CONSTRAINT ck_gusto_no_propia CHECK (cuenta_id <> autor)
);

CREATE SEQUENCE seq_respuesta START WITH 1 INCREMENT BY 1;

-- propietaria_id guarda quien respondio: la titularidad puede cambiar.
CREATE TABLE respuesta (
    id             NUMBER(10)     CONSTRAINT pk_respuesta PRIMARY KEY,
    autor          NUMBER(10)     NOT NULL,
    lugar_id       NUMBER(10)     NOT NULL,
    propietaria_id NUMBER(10)     NOT NULL CONSTRAINT fk_respuesta_propietaria REFERENCES propietaria (cuenta_id),
    texto          VARCHAR2(1000 CHAR) NOT NULL,
    fecha          DATE           DEFAULT SYSDATE NOT NULL,
    CONSTRAINT uq_respuesta_resena UNIQUE (autor, lugar_id),
    CONSTRAINT fk_respuesta_resena FOREIGN KEY (autor, lugar_id) REFERENCES resena (autor, lugar_id) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- Vistas
-- ---------------------------------------------------------------------
-- Solo los lugares operativos publican horarios. Si un lugar se cierra
-- temporalmente sus horarios se conservan pero dejan de publicarse.
CREATE OR REPLACE VIEW horario_publicado AS
    SELECT h.lugar_id, l.nombre, h.dia, h.apertura, h.cierre
    FROM horario h
    JOIN lugar l ON l.id = h.lugar_id
    WHERE l.estado = 'Operativo';
