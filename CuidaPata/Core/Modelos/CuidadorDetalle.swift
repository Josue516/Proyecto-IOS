import Foundation

struct CuidadorDetalle: Codable {
    let usuarioId: Int
    let nombreCompleto: String?
    let biografia: String?
    let anosExperiencia: Int
    let tarifaHora: Double
    let distrito: String?
    let serviciosOfrecidos: [String]
    let calificacionPromedio: Double?
    let totalResenas: Int?
}

struct SolicitudActualizarPerfilCuidador: Codable {
    let biografia: String
    let anosExperiencia: Int
    let tarifaHora: Double
    let distrito: String
    let serviciosOfrecidos: [String]
}
