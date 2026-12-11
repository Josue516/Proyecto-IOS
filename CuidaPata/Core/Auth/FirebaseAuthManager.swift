import Foundation
import FirebaseAuth

final class FirebaseAuthManager {
    static let shared = FirebaseAuthManager()
    private init() {}

    /// Registra un nuevo usuario en Firebase Auth y devuelve su UID
    func registrarUsuario(correo: String, contrasena: String) async throws -> String {
        let resultado = try await Auth.auth().createUser(withEmail: correo, password: contrasena)
        return resultado.user.uid
    }

    /// Inicia sesión en Firebase Auth y devuelve su UID
    func iniciarSesion(correo: String, contrasena: String) async throws -> String {
        let resultado = try await Auth.auth().signIn(withEmail: correo, password: contrasena)
        return resultado.user.uid
    }

    /// Cierra la sesión activa en Firebase Auth
    func cerrarSesion() {
        try? Auth.auth().signOut()
    }

    /// Devuelve el UID actual si existe una sesión activa en Firebase
    var uidActual: String? {
        Auth.auth().currentUser?.uid
    }
}
