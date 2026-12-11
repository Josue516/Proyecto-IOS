import Foundation
import Alamofire

enum ErrorAPI: LocalizedError {
    case mensajeServidor(String)
    case sinConexion(String)
    case decodificacion(String)

    var errorDescription: String? {
        switch self {
        case .mensajeServidor(let msg): return msg
        case .sinConexion(let msg): return msg
        case .decodificacion(let msg): return msg
        }
    }
}

final class APIClient {
    static let shared = APIClient()

    // URL de producción en Render
    private let baseURL = "https://cuidapata-api.onrender.com/api"

    private init() {}

    // MARK: - Construcción de Headers y URL

    private func construirHeaders(incluirToken: Bool = true) -> HTTPHeaders {
        var headers: HTTPHeaders = [
            "Content-Type": "application/json",
            "Accept": "application/json"
        ]
        if incluirToken, let sesion = CoreDataStack.shared.obtenerSesionActual() {
            headers.add(name: "Authorization", value: "Bearer \(sesion.token)")
        }
        return headers
    }

    private func construirURL(endpoint: String, adjuntarVerComo: Bool = true) -> String {
        var urlCompleta = "\(baseURL)\(endpoint)"

        if adjuntarVerComo,
           let sesion = CoreDataStack.shared.obtenerSesionActual(),
           sesion.usuario.rol == .admin,
           sesion.vistaActiva == .cuidador {
            let separador = urlCompleta.contains("?") ? "&" : "?"
            urlCompleta += "\(separador)verComo=cuidador"
        }

        return urlCompleta
    }

    // MARK: - Peticiones Genéricas (async/await)

    func solicitar<T: Decodable>(
        endpoint: String,
        metodo: HTTPMethod = .get,
        parametros: Parameters? = nil,
        incluirToken: Bool = true,
        adjuntarVerComo: Bool = true
    ) async throws -> T {
        let url = construirURL(endpoint: endpoint, adjuntarVerComo: adjuntarVerComo)
        let headers = construirHeaders(incluirToken: incluirToken)
        let encoding: ParameterEncoding = (metodo == .get) ? URLEncoding.default : JSONEncoding.default

        return try await withCheckedThrowingContinuation { continuation in
            AF.request(url, method: metodo, parameters: parametros, encoding: encoding, headers: headers)
                .validate(statusCode: 200..<300)
                .responseData { response in
                    switch response.result {
                    case .success(let data):
                        do {
                            let decodificado = try JSONDecoder().decode(T.self, from: data)
                            continuation.resume(returning: decodificado)
                        } catch {
                            continuation.resume(throwing: ErrorAPI.decodificacion("Error leyendo respuesta: \(error.localizedDescription)"))
                        }

                    case .failure(let afError):
                        if let data = response.data,
                           let errorServidor = try? JSONDecoder().decode(RespuestaErrorAPI.self, from: data),
                           let mensaje = errorServidor.error ?? errorServidor.mensaje {
                            continuation.resume(throwing: ErrorAPI.mensajeServidor(mensaje))
                        } else {
                            continuation.resume(throwing: ErrorAPI.sinConexion("Error de red: \(afError.localizedDescription)"))
                        }
                    }
                }
        }
    }

    func solicitarConCuerpoEncodable<T: Decodable, B: Encodable>(
        endpoint: String,
        metodo: HTTPMethod = .post,
        cuerpo: B,
        incluirToken: Bool = true,
        adjuntarVerComo: Bool = true
    ) async throws -> T {
        let url = construirURL(endpoint: endpoint, adjuntarVerComo: adjuntarVerComo)
        let headers = construirHeaders(incluirToken: incluirToken)

        return try await withCheckedThrowingContinuation { continuation in
            AF.request(url, method: metodo, parameters: cuerpo, encoder: JSONParameterEncoder.default, headers: headers)
                .validate(statusCode: 200..<300)
                .responseData { response in
                    switch response.result {
                    case .success(let data):
                        do {
                            let decodificado = try JSONDecoder().decode(T.self, from: data)
                            continuation.resume(returning: decodificado)
                        } catch {
                            continuation.resume(throwing: ErrorAPI.decodificacion("Error leyendo respuesta: \(error.localizedDescription)"))
                        }

                    case .failure(let afError):
                        if let data = response.data,
                           let errorServidor = try? JSONDecoder().decode(RespuestaErrorAPI.self, from: data),
                           let mensaje = errorServidor.error ?? errorServidor.mensaje {
                            continuation.resume(throwing: ErrorAPI.mensajeServidor(mensaje))
                        } else {
                            continuation.resume(throwing: ErrorAPI.sinConexion("Error de red: \(afError.localizedDescription)"))
                        }
                    }
                }
        }
    }

    // MARK: - Endpoints de Autenticación

    func sincronizarFirebase(firebaseUid: String, correo: String, nombreCompleto: String?, rol: RolUsuario?, distrito: String?, telefono: String?) async throws -> RespuestaAuth {
        var params: Parameters = [
            "firebaseUid": firebaseUid,
            "correo": correo
        ]
        if let nombreCompleto = nombreCompleto { params["nombreCompleto"] = nombreCompleto }
        if let rol = rol { params["rol"] = rol.rawValue }
        if let distrito = distrito { params["distrito"] = distrito }
        if let telefono = telefono { params["telefono"] = telefono }

        return try await solicitar(
            endpoint: "/auth/firebase",
            metodo: .post,
            parametros: params,
            incluirToken: false,
            adjuntarVerComo: false
        )
    }
}
