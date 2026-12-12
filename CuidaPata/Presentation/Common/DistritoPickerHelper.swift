import UIKit

/// Lista canónica de distritos y lógica compartida del selector.
enum DistritoHelper {

    static let distritos: [String] = [
        "Miraflores", "San Isidro", "Santiago de Surco", "San Borja",
        "La Molina", "Barranco", "Magdalena del Mar", "Jesús María",
        "Lince", "Pueblo Libre", "San Miguel", "Los Olivos",
        "San Martín de Porres", "Chorrillos", "Otro distrito"
    ]

    /// Construye el UIMenu del selector de distrito.
    /// - Parameters:
    ///   - seleccionado: Valor actualmente seleccionado.
    ///   - onSeleccion: Callback con el nuevo distrito elegido.
    static func construirMenu(seleccionado: String, onSeleccion: @escaping (String) -> Void) -> UIMenu {
        let acciones = distritos.map { distrito in
            UIAction(title: distrito, state: distrito == seleccionado ? .on : .off) { _ in
                onSeleccion(distrito)
            }
        }
        return UIMenu(title: "Selecciona tu distrito", children: acciones)
    }

    /// Devuelve `true` si el distrito está en la lista predefinida (no es "Otro distrito").
    static func esPredefinido(_ distrito: String) -> Bool {
        distritos.contains(distrito) && distrito != "Otro distrito"
    }
}
