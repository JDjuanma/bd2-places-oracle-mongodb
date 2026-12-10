// =====================================================================
// 01_colecciones.js - Parte 4: colecciones, validadores e indices
// Subsistema de ubicacion en tiempo real (MongoDB). Dos colecciones:
//   vehiculos  : un documento por vehiculo, con sus asignaciones a lineas
//                (historial embebido) y su ultima posicion conocida.
//   mediciones : un documento por cada reporte de posicion (cada 5 s).
// Los validadores fijan solo lo esencial; cualquier campo no declarado se
// acepta (no se usa additionalProperties: false), por lo que se pueden
// agregar datos nuevos sin modificar la estructura.
// Al final se definen las funciones de insercion de la aplicacion: la
// integridad referencial y las reglas entre documentos o entre elementos
// de un arreglo (asignaciones sin solapamiento, campos segun el tipo) son
// responsabilidad de la aplicacion, no del validador.
// =====================================================================
var bd = db.getSiblingDB("mapas_transporte");

bd.createCollection("vehiculos", {
    validator: {
        $jsonSchema: {
            bsonType: "object",
            required: ["_id", "tipo", "operador", "modelo", "asignaciones"],
            properties: {
                _id: {
                    bsonType: "string",
                    pattern: "^[A-Z]{3}-[0-9]{3}$",
                    description: "Código interno único del vehículo, por ejemplo BUS-001"
                },
                tipo: {
                    enum: ["Autobús", "Tranvía", "Metro", "Ferry"],
                    description: "Tipo de vehículo: Autobús, Tranvía, Metro o Ferry"
                },
                operador: { bsonType: "string", maxLength: 60, description: "Empresa operadora" },
                modelo: { bsonType: "string", maxLength: 60, description: "Modelo del vehículo" },
                capacidadPasajeros: { bsonType: "int", minimum: 1, description: "Autobús: capacidad de pasajeros (entero)" },
                pisoBajo: { bsonType: "bool", description: "Autobús: indica si es de piso bajo" },
                capacidadVehiculos: { bsonType: "int", minimum: 1, description: "Ferry: capacidad de vehículos (entero)" },
                coches: { bsonType: "int", minimum: 1, maximum: 20, description: "Tranvía y Metro: cantidad de coches" },
                lineaActual: {
                    bsonType: ["string", "null"],
                    description: "Código de la línea asignada en este momento (null si no tiene)"
                },
                asignaciones: {
                    bsonType: "array",
                    description: "Historial de asignaciones del vehículo a líneas",
                    items: {
                        bsonType: "object",
                        required: ["linea", "inicio", "fin"],
                        properties: {
                            linea: {
                                bsonType: "object",
                                required: ["codigo", "nombre"],
                                description: "Línea embebida (código y nombre)",
                                properties: {
                                    codigo: { bsonType: "string", maxLength: 10, description: "Código de la línea" },
                                    nombre: { bsonType: "string", maxLength: 80, description: "Nombre de la línea" }
                                }
                            },
                            inicio: { bsonType: "date", description: "Fecha y hora de inicio del servicio" },
                            fin: { bsonType: ["date", "null"], description: "Fecha y hora de fin (null = vigente)" }
                        }
                    }
                },
                ultima: {
                    bsonType: "object",
                    required: ["fecha", "posicion"],
                    description: "Última posición conocida (copia de la medición más reciente)",
                    properties: {
                        fecha: { bsonType: "date", description: "Fecha y hora de la medición" },
                        posicion: {
                            bsonType: "object",
                            required: ["type", "coordinates"],
                            description: "Punto GeoJSON, necesario para el índice 2dsphere (5.2)",
                            properties: {
                                type: { enum: ["Point"], description: "Siempre Point" },
                                coordinates: {
                                    bsonType: "array",
                                    maxItems: 2,
                                    items: { bsonType: "double" },
                                    description: "[longitud, latitud] en grados decimales"
                                }
                            }
                        }
                    }
                }
            }
        }
    }
});

bd.createCollection("mediciones", {
    validator: {
        $jsonSchema: {
            bsonType: "object",
            required: ["vehiculo", "fecha", "latitud", "longitud", "velocidad", "destino"],
            properties: {
                vehiculo: {
                    bsonType: "string",
                    pattern: "^[A-Z]{3}-[0-9]{3}$",
                    description: "Código del vehículo que reporta (referencia a vehiculos._id)"
                },
                fecha: { bsonType: "date", description: "Fecha y hora de la medición" },
                latitud: { bsonType: "double", minimum: -90, maximum: 90, description: "Latitud en grados decimales" },
                longitud: { bsonType: "double", minimum: -180, maximum: 180, description: "Longitud en grados decimales" },
                velocidad: { bsonType: "double", minimum: 0, maximum: 200, description: "Velocidad en km/h" },
                destino: { bsonType: "string", maxLength: 80, description: "Destino informado por el vehículo" },
                datos: {
                    bsonType: "object",
                    description: "Datos variables del instante (ocupación, temperatura, puertas, ...): abierto a nuevos campos"
                }
            }
        }
    }
});

// Indices justificados por las consultas de la Parte 5.
bd.vehiculos.createIndex({ lineaActual: 1 });                 // 5.1
bd.vehiculos.createIndex({ "ultima.posicion": "2dsphere" });  // 5.2 (proximidad)
bd.vehiculos.createIndex({ "asignaciones.linea.codigo": 1 }); // 5.4
bd.mediciones.createIndex({ vehiculo: 1, fecha: 1 });         // 5.3

// ---------------------------------------------------------------------
// Funciones de la aplicacion (reglas que el validador no puede expresar)
// ---------------------------------------------------------------------

// Alta de vehiculo: exige los datos propios de cada tipo.
function insertarVehiculo(vehiculo) {
    if (vehiculo.tipo === "Autobús" && (vehiculo.capacidadPasajeros === undefined || vehiculo.pisoBajo === undefined)) {
        throw new Error("Un autobús debe informar capacidadPasajeros y pisoBajo");
    }
    if (vehiculo.tipo === "Ferry" && vehiculo.capacidadVehiculos === undefined) {
        throw new Error("Un ferry debe informar capacidadVehiculos");
    }
    if ((vehiculo.tipo === "Tranvía" || vehiculo.tipo === "Metro") && vehiculo.coches === undefined) {
        throw new Error("Un tranvía o metro debe informar la cantidad de coches");
    }
    vehiculo.asignaciones = [];
    vehiculo.lineaActual = null;
    bd.vehiculos.insertOne(vehiculo);
}

// Asignacion a una linea: en cada momento un vehiculo presta servicio en a
// lo sumo una linea, por lo que el periodo nuevo no puede solaparse con
// ninguno de los anteriores. fin = null significa asignacion vigente.
function asignarLinea(codigoVehiculo, linea, inicio, fin) {
    var vehiculo = bd.vehiculos.findOne({ _id: codigoVehiculo });
    if (vehiculo === null) {
        throw new Error("El vehículo " + codigoVehiculo + " no existe");
    }
    if (fin !== null && fin <= inicio) {
        throw new Error("El fin de la asignación debe ser posterior al inicio");
    }
    var infinito = new Date("9999-12-31T00:00:00Z");
    var finNuevo = (fin === null) ? infinito : fin;
    for (var i = 0; i < vehiculo.asignaciones.length; i++) {
        var a = vehiculo.asignaciones[i];
        var finA = (a.fin === null) ? infinito : a.fin;
        if (inicio < finA && a.inicio < finNuevo) {
            throw new Error("El vehículo " + codigoVehiculo + " ya presta servicio en la línea " + a.linea.codigo + " en ese período");
        }
    }
    var cambios = { $push: { asignaciones: { linea: linea, inicio: inicio, fin: fin } } };
    if (fin === null) {
        cambios.$set = { lineaActual: linea.codigo };
    }
    // El filtro exige ademas el historial que se valido: si otra sesion lo
    // modifico entre la lectura y la escritura, no se guarda nada.
    var r = bd.vehiculos.updateOne({ _id: codigoVehiculo, asignaciones: vehiculo.asignaciones }, cambios);
    if (r.matchedCount === 0) {
        throw new Error("Las asignaciones del vehículo " + codigoVehiculo + " cambiaron durante la operación; vuelva a intentarlo");
    }
}

// Cierra la asignacion vigente de un vehiculo (se reescribe el arreglo).
function cerrarAsignacion(codigoVehiculo, fin) {
    var vehiculo = bd.vehiculos.findOne({ _id: codigoVehiculo });
    if (vehiculo === null) {
        throw new Error("El vehículo " + codigoVehiculo + " no existe");
    }
    var leidas = vehiculo.asignaciones;
    var asignaciones = [];
    for (var i = 0; i < leidas.length; i++) {
        var a = { linea: leidas[i].linea, inicio: leidas[i].inicio, fin: leidas[i].fin };
        if (a.fin === null) {
            if (fin <= a.inicio) {
                throw new Error("El fin de la asignación debe ser posterior al inicio");
            }
            a.fin = fin;
        }
        asignaciones.push(a);
    }
    // Solo se sobrescribe el historial si sigue siendo el que se leyo.
    var r = bd.vehiculos.updateOne({ _id: codigoVehiculo, asignaciones: leidas }, { $set: { asignaciones: asignaciones, lineaActual: null } });
    if (r.matchedCount === 0) {
        throw new Error("Las asignaciones del vehículo " + codigoVehiculo + " cambiaron durante la operación; vuelva a intentarlo");
    }
}

// Registro de una medicion: verifica que el vehiculo exista (integridad
// referencial en la aplicacion), guarda la medicion y actualiza la ultima
// posicion solo si la medicion es mas reciente que la guardada.
function registrarMedicion(codigoVehiculo, fecha, latitud, longitud, velocidad, destino, datos) {
    if (bd.vehiculos.findOne({ _id: codigoVehiculo }) === null) {
        throw new Error("El vehículo " + codigoVehiculo + " no existe");
    }
    bd.mediciones.insertOne({
        vehiculo: codigoVehiculo,
        fecha: fecha,
        latitud: Double(latitud),
        longitud: Double(longitud),
        velocidad: Double(velocidad),
        destino: destino,
        datos: datos
    });
    bd.vehiculos.updateOne(
        { _id: codigoVehiculo, $or: [{ ultima: { $exists: false } }, { "ultima.fecha": { $lt: fecha } }] },
        { $set: { ultima: { fecha: fecha, posicion: { type: "Point", coordinates: [Double(longitud), Double(latitud)] } } } }
    );
}

print("Colecciones creadas: " + bd.getCollectionNames().sort().join(", "));
