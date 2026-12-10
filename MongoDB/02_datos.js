// =====================================================================
// 02_datos.js - Parte 4.c: datos de prueba
// Coherentes con la Parte 1.d: mismas ciudades (Montevideo), destinos que
// son lugares cargados en Oracle (Galería Centro, Terminal Puerto) y
// posiciones en sus coordenadas. Mediciones del 19/11/2026 (UTC).
// Se cargan con las funciones de la aplicacion de 01_colecciones.js.
// =====================================================================
var bd = db.getSiblingDB("mapas_transporte");

function hora(hhmm) {
    return new Date("2026-11-19T" + hhmm + ":00Z");
}

var linea42 = { codigo: "42", nombre: "Línea 42 - Centro / Aeropuerto" };
var lineaP1 = { codigo: "P1", nombre: "Línea P1 - Ciudad Vieja / Terminal Puerto" };

insertarVehiculo({ _id: "BUS-001", tipo: "Autobús", operador: "CUTCSA", modelo: "Yutong E12",
                   capacidadPasajeros: NumberInt(80), pisoBajo: true });
insertarVehiculo({ _id: "BUS-002", tipo: "Autobús", operador: "CUTCSA", modelo: "Mercedes O500",
                   capacidadPasajeros: NumberInt(70), pisoBajo: false });
insertarVehiculo({ _id: "FER-001", tipo: "Ferry", operador: "Bahía SA", modelo: "Costero 30",
                   capacidadVehiculos: NumberInt(18) });
insertarVehiculo({ _id: "TRA-001", tipo: "Tranvía", operador: "Riel Urbano", modelo: "T2",
                   coches: NumberInt(3) });
insertarVehiculo({ _id: "MET-001", tipo: "Metro", operador: "Riel Urbano", modelo: "M4",
                   coches: NumberInt(4), climatizado: true });   // campo extra: se admite sin cambiar el esquema

// Historial de asignaciones (BUS-001 cambia de linea; MET-001 ya termino).
asignarLinea("MET-001", linea42, hora("07:00"), hora("08:00"));
asignarLinea("BUS-001", lineaP1, hora("08:00"), hora("09:00"));
asignarLinea("BUS-002", linea42, hora("08:00"), null);
asignarLinea("BUS-001", linea42, hora("09:00"), null);
asignarLinea("FER-001", lineaP1, hora("09:00"), null);
// TRA-001 no tiene asignaciones.

// Mediciones: el conjunto de datos variables cambia de un vehiculo a otro.
// BUS-001 llega fuera de orden (10:05 antes que 10:00 y 10:02).
registrarMedicion("BUS-001", hora("10:05"), -34.905, -56.164, 19, "Aeropuerto", { ocupacion: "Media" });
registrarMedicion("BUS-001", hora("10:00"), -34.910, -56.170, 15, "Aeropuerto", { temperatura: 22.5 });
registrarMedicion("BUS-001", hora("10:02"), -34.908, -56.167, 21, "Aeropuerto", { ocupacion: "Alta", puertas: "Cerradas" });
registrarMedicion("BUS-002", hora("10:05"), -34.850, -56.100, 32, "Galería Centro", { puertas: "Cerradas" });
registrarMedicion("FER-001", hora("10:03"), -34.900, -56.200, 12, "Terminal Puerto", { bicicletas: NumberInt(6) });
registrarMedicion("MET-001", hora("10:04"), -34.9065, -56.172, 40, "Galería Centro", {});

print("Vehículos: " + bd.vehiculos.countDocuments({}) + " | Mediciones: " + bd.mediciones.countDocuments({}));
