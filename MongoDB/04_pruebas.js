// =====================================================================
// 04_pruebas.js - pruebas de validadores, reglas de la aplicacion y
// resultados de 5.1-5.4. Cada caso viola una sola condicion.
// Si algo no se comporta como se espera se lanza una excepcion y mongosh
// termina con codigo de salida distinto de 0.
// Requiere 01, 02 y 03 cargados en la misma sesion.
// =====================================================================
var bd = db.getSiblingDB("mapas_transporte");
var cantidadPruebas = 0;

// Ejecuta accion y exige que falle. codigo = 121 para el validador
// (Document failed validation); null para errores de la aplicacion.
function debeFallar(caso, codigo, accion) {
    try {
        accion();
    } catch (e) {
        if (codigo === null || e.code === codigo) {
            cantidadPruebas++;
            print("OK  " + caso + "  ->  " + (codigo === null ? e.message : "rechazado por el validador (código " + e.code + ")"));
            return;
        }
        throw e;
    }
    throw new Error("Se aceptó indebidamente: " + caso);
}

function verificar(caso, condicion) {
    if (!condicion) {
        throw new Error("Falló: " + caso);
    }
    cantidadPruebas++;
    print("OK  " + caso);
}

print("--- Validador de vehiculos ---");
debeFallar("tipo fuera del enum", 121, function () {
    bd.vehiculos.insertOne({ _id: "BIC-001", tipo: "Bicicleta", operador: "X", modelo: "Y", asignaciones: [] });
});
debeFallar("falta el operador (required)", 121, function () {
    bd.vehiculos.insertOne({ _id: "BUS-010", tipo: "Autobús", modelo: "Y", asignaciones: [] });
});
debeFallar("código que no cumple el patrón", 121, function () {
    bd.vehiculos.insertOne({ _id: "bus10", tipo: "Autobús", operador: "X", modelo: "Y", asignaciones: [] });
});
debeFallar("capacidad de pasajeros que no es entero", 121, function () {
    bd.vehiculos.insertOne({ _id: "BUS-011", tipo: "Autobús", operador: "X", modelo: "Y", capacidadPasajeros: "setenta",
                             pisoBajo: true, asignaciones: [] });
});
debeFallar("asignación sin inicio", 121, function () {
    bd.vehiculos.updateOne({ _id: "TRA-001" }, { $push: { asignaciones: { linea: { codigo: "T1", nombre: "Tranvía 1" }, fin: null } } });
});
debeFallar("última posición que no es un Point", 121, function () {
    bd.vehiculos.updateOne({ _id: "TRA-001" }, { $set: { ultima: { fecha: new Date(), posicion: { type: "Polygon", coordinates: [Double(-56.1), Double(-34.9)] } } } });
});

print("--- Validador de mediciones ---");
debeFallar("latitud 95 (maximum)", 121, function () {
    bd.mediciones.insertOne({ vehiculo: "BUS-001", fecha: new Date(), latitud: Double(95), longitud: Double(-56.1),
                              velocidad: Double(10), destino: "Centro" });
});
debeFallar("velocidad negativa (minimum)", 121, function () {
    bd.mediciones.insertOne({ vehiculo: "BUS-001", fecha: new Date(), latitud: Double(-34.9), longitud: Double(-56.1),
                              velocidad: Double(-5), destino: "Centro" });
});
debeFallar("velocidad 30 escrita como entero (debe ser double)", 121, function () {
    bd.mediciones.insertOne({ vehiculo: "BUS-001", fecha: new Date(), latitud: Double(-34.9), longitud: Double(-56.1),
                              velocidad: 30, destino: "Centro" });
});
debeFallar("falta el destino (required)", 121, function () {
    bd.mediciones.insertOne({ vehiculo: "BUS-001", fecha: new Date(), latitud: Double(-34.9), longitud: Double(-56.1),
                              velocidad: Double(10) });
});

print("--- Reglas de la aplicacion ---");
debeFallar("ferry sin capacidad de vehículos", null, function () {
    insertarVehiculo({ _id: "FER-002", tipo: "Ferry", operador: "Bahía SA", modelo: "Costero 20" });
});
debeFallar("asignación superpuesta (BUS-001 ya está en la 42 desde las 09:00)", null, function () {
    asignarLinea("BUS-001", lineaP1, hora("10:00"), null);
});
debeFallar("asignación con fin anterior al inicio", null, function () {
    asignarLinea("TRA-001", lineaP1, hora("12:00"), hora("11:00"));
});
debeFallar("medición de un vehículo inexistente (integridad referencial)", null, function () {
    registrarMedicion("BUS-999", hora("10:06"), -34.9, -56.1, 10, "Centro", {});
});
var antes = bd.mediciones.countDocuments({});
registrarMedicion("BUS-002", hora("10:06"), -34.851, -56.101, 30, "Galería Centro", { nivelBateria: NumberInt(77) });
verificar("se acepta una medición con un dato nuevo (datos.nivelBateria) sin cambiar el esquema",
          bd.mediciones.countDocuments({}) === antes + 1);
registrarMedicion("BUS-001", hora("09:59"), -34.920, -56.180, 10, "Aeropuerto", {});
verificar("una medición atrasada no reemplaza la última posición de BUS-001",
          bd.vehiculos.findOne({ _id: "BUS-001" }).ultima.fecha.getTime() === hora("10:05").getTime());
cerrarAsignacion("FER-001", hora("11:00"));
asignarLinea("FER-001", lineaP1, hora("12:00"), null);
verificar("se cierra una asignación y se abre otra sin solapamiento",
          bd.vehiculos.findOne({ _id: "FER-001" }).asignaciones.length === 2);

print("--- Resultados de las consultas (datos de 02_datos.js) ---");
verificar("5.1 devuelve BUS-001 y BUS-002 (MET-001 ya no está en la 42)",
          r51.map(function (v) { return v._id; }).join() === "BUS-001,BUS-002");
verificar("5.1 la posición de BUS-001 es la de las 10:05 aunque llegó primero",
          r51[0].ultima.posicion.coordinates.join() === "-56.164,-34.905");
verificar("5.2 dentro de 1 km de Galería Centro: BUS-001 (0 m) y MET-001 (< 1000 m)",
          r52.map(function (v) { return v._id; }).join() === "BUS-001,MET-001" && r52[1].metros < 1000);
verificar("5.3 devuelve las 3 mediciones de BUS-001 en orden cronológico",
          r53.length === 3 && r53[0].fecha < r53[1].fecha && r53[1].fecha < r53[2].fecha);
verificar("5.4 historial de la 42 ordenado: MET-001, BUS-002, BUS-001",
          r54.map(function (v) { return v.vehiculo; }).join() === "MET-001,BUS-002,BUS-001");

print("TODAS LAS PRUEBAS OK (" + cantidadPruebas + " casos)");
