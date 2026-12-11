import Foundation

struct RespuestaErrorAPI: Codable {
    let error: String?
    let mensaje: String?
}

struct RespuestaMensajeAPI: Codable {
    let mensaje: String
}

struct RespuestaEliminadoAPI: Codable {
    let eliminado: Bool
}
