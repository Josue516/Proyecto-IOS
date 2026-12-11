import Foundation

struct Mascota: Codable {
    let id: Int
    let duenoId: Int?
    let nombre: String
    let especie: String
    let raza: String?
    let edad: Int?
    let tamano: String?
    let necesidadesEspeciales: String?
}

struct SolicitudCrearMascota: Codable {
    let nombre: String
    let especie: String
    let raza: String
    let edad: Int
    let tamano: String
    let necesidadesEspeciales: String
}

struct SolicitudActualizarMascota: Codable {
    let edad: Int
    let tamano: String
    let necesidadesEspeciales: String
}
