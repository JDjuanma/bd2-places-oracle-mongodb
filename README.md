# Base de datos de lugares y transporte: Oracle + MongoDB

Obligatorio de **Bases de Datos II** (Universidad ORT Uruguay, 2026).

Modelo de datos inspirado en un servicio de mapas: lugares, cuentas, reseñas, fotos, horarios y titularidad de comercios en **Oracle (PL/SQL)**, y seguimiento de vehículos de transporte público con consultas geoespaciales en **MongoDB**.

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
- `docs/esquema_relacional.drawio`: diagrama del modelo relacional (se abre con [diagrams.net](https://app.diagrams.net))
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
