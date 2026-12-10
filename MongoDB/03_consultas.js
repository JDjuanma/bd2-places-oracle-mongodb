// =====================================================================
// 03_consultas.js - Parte 5: requerimientos 5.1 a 5.4
// =====================================================================
var bd = db.getSiblingDB("mapas_transporte");

// 5.1 Coordenadas de la ultima posicion conocida de todos los vehiculos de
// una linea. Supuesto: "de una linea" = asignados actualmente a la linea.
// Se usa la ultima posicion embebida (ultima), que mantiene registrarMedicion.
function posicionesLinea(codigoLinea) {
    return bd.vehiculos.find(
        { lineaActual: codigoLinea },
        { _id: 1, tipo: 1, "ultima.fecha": 1, "ultima.posicion.coordinates": 1 }
    ).sort({ _id: 1 }).toArray();
}

// 5.2 Vehiculos a menos de 1 km de un punto (segun su ultima posicion).
// $geoNear usa el indice 2dsphere y calcula la distancia en metros.
function vehiculosCercanos(latitud, longitud) {
    return bd.vehiculos.aggregate([
        { $geoNear: {
            near: { type: "Point", coordinates: [longitud, latitud] },
            key: "ultima.posicion",
            distanceField: "metros",
            maxDistance: 1000,
            spherical: true
        } },
        { $project: { _id: 1, tipo: 1, metros: 1, "ultima.posicion.coordinates": 1 } }
    ]).toArray();
}

// 5.3 Recorrido de un vehiculo en un intervalo [desde, hasta], en orden.
function recorrido(codigoVehiculo, desde, hasta) {
    return bd.mediciones.find(
        { vehiculo: codigoVehiculo, fecha: { $gte: desde, $lte: hasta } },
        { _id: 0, fecha: 1, latitud: 1, longitud: 1, velocidad: 1 }
    ).sort({ fecha: 1 }).toArray();
}

// 5.4 Historial de asignaciones de una linea con los datos de cada vehiculo.
// Una fila por asignacion: $unwind separa el arreglo y el segundo $match
// descarta las asignaciones del mismo vehiculo a otras lineas.
function historialLinea(codigoLinea) {
    return bd.vehiculos.aggregate([
        { $match: { "asignaciones.linea.codigo": codigoLinea } },
        { $unwind: "$asignaciones" },
        { $match: { "asignaciones.linea.codigo": codigoLinea } },
        { $project: {
            _id: 0,
            vehiculo: "$_id",
            tipo: 1, operador: 1, modelo: 1,
            capacidadPasajeros: 1, pisoBajo: 1, capacidadVehiculos: 1, coches: 1,
            inicio: "$asignaciones.inicio",
            fin: "$asignaciones.fin"
        } },
        { $sort: { inicio: 1 } }
    ]).toArray();
}

var r51 = posicionesLinea("42");
var r52 = vehiculosCercanos(-34.905, -56.164);   // Galería Centro (lugar 10 de Oracle)
var r53 = recorrido("BUS-001", new Date("2026-11-19T10:00:00Z"), new Date("2026-11-19T10:10:00Z"));
var r54 = historialLinea("42");

// Cada documento del resultado se imprime en una linea (JSON).
function mostrar(resultado) {
    resultado.forEach(function (d) { print(JSON.stringify(d)); });
    print("(" + resultado.length + " documentos)");
}

print("--- 5.1 Última posición de los vehículos de la línea 42 ---");
mostrar(r51);
print("--- 5.2 Vehículos a menos de 1 km de Galería Centro (-34.905, -56.164) ---");
mostrar(r52);
print("--- 5.3 Recorrido de BUS-001 entre 10:00 y 10:10 (UTC) ---");
mostrar(r53);
print("--- 5.4 Historial de asignaciones de la línea 42 ---");
mostrar(r54);
