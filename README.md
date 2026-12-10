# Base de datos de lugares y transporte: Oracle + MongoDB

Obligatorio de **Bases de Datos II** (Universidad ORT Uruguay, 2026).

Modelo de datos inspirado en un servicio de mapas: lugares, cuentas, reseñas, fotos, horarios y titularidad de comercios en **Oracle (PL/SQL)**, y seguimiento de vehículos de transporte público con consultas geoespaciales en **MongoDB**.

## Modelo relacional

```mermaid
erDiagram
    CUENTA ||--o{ TELEFONO_CUENTA : ""
    CUENTA ||--o| GUIA : ""
    CUENTA ||--o| PROPIETARIA : ""
    CUENTA ||--o{ FOTO : ""
    CUENTA ||--o{ RESENA : ""
    CUENTA ||--o{ GUSTO : ""
    PROPIETARIA ||--o{ ADMINISTRACION : ""
    PROPIETARIA ||--o{ RESPUESTA : ""
    CATEGORIA ||--o{ LUGAR : ""
    CATEGORIA ||--o{ SECUNDARIA : ""
    LUGAR |o--o{ LUGAR : "contiene"
    LUGAR ||--o| ADMINISTRACION : ""
    LUGAR ||--o{ TELEFONO_LUGAR : ""
    LUGAR ||--o{ WEB_LUGAR : ""
    LUGAR ||--o{ SECUNDARIA : ""
    LUGAR ||--o{ HORARIO : ""
    LUGAR ||--o{ FOTO : ""
    LUGAR ||--o{ RESENA : ""
    RESENA ||--o{ GUSTO : ""
    RESENA ||--o{ RESPUESTA : ""
    ADMINISTRACION {
        NUMBER lugar_id PK,FK
        NUMBER propietaria_id FK
        DATE desde
    }
    CATEGORIA {
        NUMBER id PK
        VARCHAR2 nombre
        VARCHAR2 descripcion
    }
    CUENTA {
        NUMBER id PK
        VARCHAR2 correo
        VARCHAR2 nombre
        VARCHAR2 pais
        VARCHAR2 idioma
        DATE alta
        VARCHAR2 estado
    }
    FOTO {
        NUMBER lugar_id PK,FK
        NUMBER numero PK
        NUMBER autor FK
        DATE toma
        DATE subida
        VARCHAR2 descripcion
    }
    GUIA {
        NUMBER cuenta_id PK,FK
        DATE ingreso
        NUMBER nivel
        NUMBER puntos
    }
    GUSTO {
        NUMBER cuenta_id PK,FK
        NUMBER autor PK,FK
        NUMBER lugar_id PK,FK
        DATE fecha
    }
    HORARIO {
        NUMBER lugar_id PK,FK
        NUMBER dia PK
        NUMBER apertura PK
        NUMBER cierre
    }
    LUGAR {
        NUMBER id PK
        VARCHAR2 nombre
        VARCHAR2 calle
        VARCHAR2 numero
        VARCHAR2 ciudad
        VARCHAR2 pais
        NUMBER latitud
        NUMBER longitud
        VARCHAR2 estado
        NUMBER puntuacion
        NUMBER categoria_id FK
        NUMBER contenedor_id FK
    }
    PROPIETARIA {
        NUMBER cuenta_id PK,FK
        VARCHAR2 razon_social
        NUMBER rut
        DATE verificada
        VARCHAR2 metodo
    }
    RESENA {
        NUMBER autor PK,FK
        NUMBER lugar_id PK,FK
        NUMBER puntaje
        VARCHAR2 texto
        DATE publicada
        VARCHAR2 idioma
    }
    RESPUESTA {
        NUMBER id PK
        NUMBER autor FK
        NUMBER lugar_id FK
        NUMBER propietaria_id FK
        VARCHAR2 texto
        DATE fecha
    }
    SECUNDARIA {
        NUMBER lugar_id PK,FK
        NUMBER categoria_id PK,FK
    }
    TELEFONO_CUENTA {
        NUMBER cuenta_id PK,FK
        VARCHAR2 telefono PK
    }
    TELEFONO_LUGAR {
        NUMBER lugar_id PK,FK
        VARCHAR2 telefono PK
    }
    WEB_LUGAR {
        NUMBER lugar_id PK,FK
        VARCHAR2 sitio PK
    }
```

## Qué incluye

### Oracle (`SQL/`)

| Script | Contenido |
|---|---|
| `01_estructura.sql` | 15 tablas, restricciones (PK, FK, CHECK, UNIQUE), secuencias y la vista `horario_publicado` |
| `02_triggers.sql` | 14 triggers con reglas de negocio que no se pueden expresar como restricciones |
| `03_servicios.sql` | 8 procedimientos almacenados con validación y errores de aplicación |
| `04_datos_prueba.sql` | Datos de prueba |
| `05_pruebas.sql` | Casos de prueba de éxito y de error para cada regla |
| `06_plan_ejecucion.sql` | Análisis de planes con `EXPLAIN PLAN` e índices |
| `ejecutar_todo.sql` | Ejecuta los scripts en orden |

**Reglas de negocio implementadas con triggers**, entre otras:
- Jerarquía de lugares (un lugar dentro de otro) sin ciclos
- Horarios sin solapamiento, solo para lugares operativos
- Límite diario de reseñas por cuenta
- Solo la propietaria que administra un lugar puede responder sus reseñas, y una cuenta suspendida no puede hacerlo
- Triggers de sentencia para evitar el error de **tabla mutante** (ORA-04091)

**Servicios (procedimientos):** `sp_crear_lugar`, `sp_transferir_titularidad`, `sp_subir_foto`, `sp_suspender_cuenta`, `sp_publicar_resena`, `sp_responder_resena`, `sp_dar_me_gusta`, `sp_ranking_guias`.

### MongoDB (`MongoDB/`)

Base `mapas_transporte` con las colecciones `vehiculos` y `mediciones`:
- Validación de esquema con `$jsonSchema`
- Índice `2dsphere` y consultas de proximidad con `$geoNear`
- Última posición embebida en el vehículo para leerla rápido, e historial de mediciones en una colección aparte
- Consultas: posiciones por línea, vehículos a menos de 1 km de un punto, recorrido de un vehículo e historial de una línea
- 22 pruebas automatizadas

### Otros
- `docs/esquema_relacional.drawio`: diagrama del modelo relacional (se abre con [diagrams.net](https://app.diagrams.net)); `docs/er.mmd` es la versión Mermaid de arriba
- `evidencia/`: salidas reales de la instalación, las pruebas y los planes de ejecución

## Cómo ejecutar

**Oracle** (18c / 19c / 21c XE), con un usuario de pruebas (no SYS ni SYSTEM):

```
sqlplus usuario/clave@localhost:1521/XEPDB1 @SQL/ejecutar_todo.sql
```

En la primera ejecución, los `DROP` iniciales dan `ORA-00942` porque los objetos todavía no existen. Es esperable.

**MongoDB**:

```
mongosh --quiet --file MongoDB/ejecutar.js
```

Debe terminar con `TODAS LAS PRUEBAS OK (22 casos)`.

## Tecnologías

Oracle Database · PL/SQL · MongoDB · mongosh
