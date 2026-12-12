import Foundation

struct SolicitudServicio: Codable {
    let id: Int
    let duenoId: Int?
    let cuidadorId: Int?
    let mascotaId: Int?
    let nombreDueno: String?
    let nombreCuidador: String?
    let nombreMascota: String?
    let especieMascota: String?
    let tipoServicio: String
    let fechaProgramada: String?
    let fechaProgramadaISO: String?
    let horas: Int
    let tarifaHora: Double?
    let subtotal: Double
    let comisionPlataforma: Double?
    let gananciaCuidador: Double?
    let estado: EstadoSolicitud
    let estaPagado: Bool
    let estadoPago: EstadoPago?
    let notas: String?
    let ultimaActualizacionTexto: String?
}

struct SolicitudCrearServicio: Codable {
    let cuidadorId: Int
    let mascotaId: Int
    let tipoServicio: String
    let fechaProgramada: String
    let horas: Int
    let notas: String
}

struct RespuestaCrearSolicitud: Codable {
    let id: Int
    let estado: EstadoSolicitud
    let estaPagado: Bool
    let estadoPago: EstadoPago
    let tarifaHora: Double
    let horas: Int
    let subtotal: Double
    let comisionPlataforma: Double
    let gananciaCuidador: Double
}

struct RespuestaEstadoSolicitud: Codable {
    let id: Int
    let estado: EstadoSolicitud
    let estaPagado: Bool?
    let estadoPago: EstadoPago?
}

struct ActualizacionServicio: Codable {
    let id: Int
    let solicitudId: Int?
    let mensaje: String
    let fechaCreacion: String?
}

struct SolicitudCalificacion: Codable {
    let estrellas: Int
    let comentario: String
}

struct RespuestaCalificacion: Codable {
    let calificado: Bool
    let estrellas: Int
}

extension SolicitudServicio {
    /// Devuelve una copia del struct actualizando solo los campos de estado de la respuesta.
    func aplicando(_ respuesta: RespuestaEstadoSolicitud) -> SolicitudServicio {
        SolicitudServicio(
            id: id,
            duenoId: duenoId,
            cuidadorId: cuidadorId,
            mascotaId: mascotaId,
            nombreDueno: nombreDueno,
            nombreCuidador: nombreCuidador,
            nombreMascota: nombreMascota,
            especieMascota: especieMascota,
            tipoServicio: tipoServicio,
            fechaProgramada: fechaProgramada,
            fechaProgramadaISO: fechaProgramadaISO,
            horas: horas,
            tarifaHora: tarifaHora,
            subtotal: subtotal,
            comisionPlataforma: comisionPlataforma,
            gananciaCuidador: gananciaCuidador,
            estado: respuesta.estado,
            estaPagado: respuesta.estaPagado ?? estaPagado,
            estadoPago: respuesta.estadoPago ?? estadoPago,
            notas: notas,
            ultimaActualizacionTexto: ultimaActualizacionTexto
        )
    }
}
