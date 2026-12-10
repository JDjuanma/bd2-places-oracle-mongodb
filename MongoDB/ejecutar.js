// =====================================================================
// ejecutar.js - ejecuta toda la parte MongoDB desde la raiz de la entrega:
//     mongosh --quiet --file MongoDB/ejecutar.js
// Borra y recrea la base mapas_transporte, por lo que se puede repetir.
// =====================================================================
db.getSiblingDB("mapas_transporte").dropDatabase();
load("MongoDB/01_colecciones.js");
load("MongoDB/02_datos.js");
load("MongoDB/03_consultas.js");
load("MongoDB/04_pruebas.js");
