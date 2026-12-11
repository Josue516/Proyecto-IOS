import UIKit

final class PerfilCuidadorViewController: UIViewController {

    private let tarjetaResumenLabel: UILabel = {
        let l = UILabel()
        l.numberOfLines = 0
        l.font = .systemFont(ofSize: 16)
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        view.addSubview(tarjetaResumenLabel)

        NSLayoutConstraint.activate([
            tarjetaResumenLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            tarjetaResumenLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            tarjetaResumenLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarResumen()
    }

    private func cargarResumen() {
        let esAdmin = CoreDataStack.shared.obtenerSesionActual()?.usuario.rol == .admin
        let parametros: [String: Any]? = esAdmin ? ["verComo": "cuidador"] : nil

        Task {
            do {
                let resumen: ResumenPerfil = try await APIClient.shared.solicitar(
                    endpoint: "/profile/summary",
                    parametros: parametros
                )
                await MainActor.run {
                    let serviciosTxt = resumen.perfilCuidador?.serviciosOfrecidos
                        .map { $0.replacingOccurrences(of: "_", with: " ").capitalized }
                        .joined(separator: ", ") ?? "No configurados"
                    let tarifaTxt = String(format: "S/ %.2f/h", resumen.perfilCuidador?.tarifaHora ?? 0.0)

                    self.tarjetaResumenLabel.text = """
                    🧑‍⚕️ \(resumen.usuario.nombreCompleto)
                    📧 \(resumen.usuario.correo)
                    📍 Distrito activo: \(resumen.perfilCuidador?.distrito ?? resumen.usuario.distrito ?? "Lima")

                    💼 Resumen Profesional
                    • Modalidades activas: \(serviciosTxt)
                    • Tarifa publicada: \(tarifaTxt)
                    • Calificación: ⭐️ \(String(format: "%.1f", resumen.calificacionPromedio)) (\(resumen.totalResenas) reseñas)

                    💰 Balance de Ganancias
                    • Servicios completados: \(resumen.cantidadCompletados)
                    • Ganancias liberadas (85 %): S/ \(String(format: "%.2f", resumen.montoTotal))
                    """
                }
            } catch {
                await MainActor.run {
                    self.tarjetaResumenLabel.text = "No se pudo cargar el perfil: \(error.localizedDescription)"
                }
            }
        }
    }
}

