import Foundation

enum RolUsuario: String, Codable, CaseIterable {
    case dueno
    case cuidador
    case admin

    var tituloMostrar: String {
        switch self {
        case .dueno: return "Dueño"
        case .cuidador: return "Cuidador"
        case .admin: return "Administrador"
        }
    }
}

enum EstadoSolicitud: String, Codable, CaseIterable {
    case pendiente
    case aceptado
    case rechazado
    case enCurso = "en_curso"
    case completado
    case cancelado

    var tituloMostrar: String {
        switch self {
        case .pendiente: return "Pendiente"
        case .aceptado: return "Aceptado"
        case .rechazado: return "Rechazado"
        case .enCurso: return "En curso"
        case .completado: return "Completado"
        case .cancelado: return "Cancelado"
        }
    }
}

enum TipoServicio: String, Codable, CaseIterable {
    case paseo
    case cuidadoDomicilio = "cuidado_domicilio"
    case guarderia

    var tituloMostrar: String {
        switch self {
        case .paseo: return "Paseo"
        case .cuidadoDomicilio: return "A domicilio"
        case .guarderia: return "Guardería"
        }
    }
}

enum TamanoMascota: String, Codable, CaseIterable {
    case pequeno
    case mediano
    case grande

    var tituloMostrar: String {
        switch self {
        case .pequeno: return "Pequeño"
        case .mediano: return "Mediano"
        case .grande: return "Grande"
        }
    }
}

enum EstadoPago: String, Codable, CaseIterable {
    case retenido
    case liberado
    case reembolsado

    var tituloMostrar: String {
        switch self {
        case .retenido: return "Pago retenido en garantía"
        case .liberado: return "Pago liberado al cuidador"
        case .reembolsado: return "Pago reembolsado"
        }
    }
}
