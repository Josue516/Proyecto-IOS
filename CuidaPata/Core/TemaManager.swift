import UIKit

/// Gestiona el tema visual (claro / oscuro / sistema) de toda la app.
/// Guarda la preferencia en UserDefaults y la aplica a la ventana activa.
final class TemaManager {
    static let shared = TemaManager()
    private init() {}

    private let clave = "cp_tema_usuario"

    // MARK: - Estado actual

    /// `nil` significa "seguir el sistema".
    var temaGuardado: UIUserInterfaceStyle {
        get {
            let valor = UserDefaults.standard.integer(forKey: clave)
            return UIUserInterfaceStyle(rawValue: valor) ?? .unspecified
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: clave)
        }
    }

    var esModoOscuro: Bool {
        switch temaGuardado {
        case .dark: return true
        case .light: return false
        case .unspecified: fallthrough
        @unknown default:
            return UIScreen.main.traitCollection.userInterfaceStyle == .dark
        }
    }

    // MARK: - Aplicar

    /// Aplica el tema a la ventana y persiste la preferencia.
    func aplicar(_ estilo: UIUserInterfaceStyle, en ventana: UIWindow?) {
        temaGuardado = estilo
        ventana?.overrideUserInterfaceStyle = estilo
    }

    /// Alterna entre claro y oscuro (nunca deja "sistema" al alternar manualmente).
    @discardableResult
    func alternar(en ventana: UIWindow?) -> UIUserInterfaceStyle {
        let nuevo: UIUserInterfaceStyle = esModoOscuro ? .light : .dark
        aplicar(nuevo, en: ventana)
        return nuevo
    }

    /// Restaura el tema guardado sobre una ventana recién creada.
    func restaurar(en ventana: UIWindow?) {
        ventana?.overrideUserInterfaceStyle = temaGuardado
    }
}
