import UIKit

final class PerfilCuidadorViewController: UIViewController {

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .cpFondo
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .vertical
        stackView.spacing = 12
        view.addSubview(scrollView)
        scrollView.addSubview(stackView)
        let recarga = UIRefreshControl()
        recarga.addAction(UIAction { [weak self] _ in
            self?.cargarResumen()
        }, for: .valueChanged)
        scrollView.refreshControl = recarga

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            stackView.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 16),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            stackView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -24)
        ])
    }

    private func mostrar(_ vistas: [UIView]) {
        scrollView.refreshControl?.endRefreshing()
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        vistas.forEach { stackView.addArrangedSubview($0) }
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
                    let perfil = resumen.perfilCuidador
                    self.mostrar([
                        EstiloCP.encabezado(
                            nombre: resumen.usuario.nombreCompleto, correo: resumen.usuario.correo,
                            detalle: "Distrito: \(perfil?.distrito ?? resumen.usuario.distrito ?? "Lima")"),
                        EstiloCP.dato(icono: "banknote.fill", valor: String(format: "S/ %.2f", resumen.montoTotal),
                                      titulo: "Ganancias liberadas", detalle: "Tu 85 % de los servicios", color: .cpMenta),
                        EstiloCP.fila([
                            EstiloCP.dato(icono: "checkmark.seal.fill", valor: "\(resumen.cantidadCompletados)",
                                          titulo: "Servicios", detalle: "Completados", color: .cpCielo),
                            EstiloCP.dato(icono: "star.fill", valor: String(format: "%.1f", resumen.calificacionPromedio),
                                          titulo: "Nota", detalle: "\(resumen.totalResenas) reseñas", color: .cpLila),
                            EstiloCP.dato(icono: "clock.fill", valor: String(format: "S/ %.0f", perfil?.tarifaHora ?? 0),
                                          titulo: "Por hora", detalle: String(format: "S/ %.2f", perfil?.tarifaHora ?? 0), color: .cpDurazno)
                        ]),
                        EstiloCP.tarjeta([EstiloCP.etiqueta("Modalidades activas", .headline, .semibold),
                                          EstiloCP.etiqueta(serviciosTxt)])
                    ])
                }
            } catch {
                await MainActor.run {
                    self.mostrar([EstiloCP.tarjeta(
                        [EstiloCP.etiqueta("No se pudo cargar el perfil: \(error.localizedDescription)")], color: .cpDurazno)])
                }
            }
        }
    }
}
