import Foundation

struct Usuario: Codable {
    let id: Int
    let nombreCompleto: String
    let correo: String
    let telefono: String?
    let distrito: String?
    let rol: RolUsuario
    let firebaseUid: String?
    let estaActivo: Bool?
}

struct RespuestaAuth: Codable {
    let mensaje: String?
    let token: String
    let usuario: Usuario
}

struct ResumenPerfil: Codable {
    let usuario: Usuario
    let calificacionPromedio: Double
    let totalResenas: Int
    let montoTotal: Double
    let cantidadCompletados: Int
    let perfilCuidador: CuidadorDetalle?
}

struct SolicitudActualizarPerfilUsuario: Codable {
    let distrito: String
}
