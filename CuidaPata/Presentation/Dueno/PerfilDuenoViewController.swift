import UIKit

final class PerfilDuenoViewController: UIViewController {

    private var resumenActual: ResumenPerfil?

    private let distritosLima = [
        "Miraflores", "San Isidro", "Santiago de Surco", "San Borja",
        "La Molina", "Barranco", "Magdalena del Mar", "Jesús María",
        "Lince", "Pueblo Libre", "San Miguel", "Los Olivos",
        "San Martín de Porres", "Chorrillos", "Otro distrito"
    ]
    private var distritoSeleccionado: String = "Miraflores"

    // MARK: - Elementos UI

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    private let tarjetaInfoLabel: UILabel = {
        let l = UILabel()
        l.numberOfLines = 0
        l.font = .systemFont(ofSize: 15)
        return l
    }()

    private lazy var selectorDistritoButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.title = "📍 Distrito: Miraflores ▾"
        config.baseForegroundColor = .label
        config.baseBackgroundColor = .systemBackground
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)

        let btn = UIButton(configuration: config)
        btn.contentHorizontalAlignment = .leading
        btn.showsMenuAsPrimaryAction = true
        btn.heightAnchor.constraint(equalToConstant: 46).isActive = true
        return btn
    }()

    private let otroDistritoTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "Escribe tu distrito"
        tf.borderStyle = .roundedRect
        tf.backgroundColor = .systemBackground
        tf.isHidden = true
        tf.heightAnchor.constraint(equalToConstant: 44).isActive = true
        return tf
    }()

    private let botonGuardarDatos: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Guardar Distrito"
        config.baseBackgroundColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0) // #2E9E6B
        config.cornerStyle = .medium
        config.buttonSize = .large
        return UIButton(configuration: config)
    }()

    private let metodoPagoLabel: UILabel = {
        let l = UILabel()
        l.numberOfLines = 0
        l.font = .systemFont(ofSize: 14)
        l.textColor = .secondaryLabel
        return l
    }()

    private let botonEliminarPago: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.title = "Eliminar Método de Pago Guardado"
        config.baseForegroundColor = .systemRed
        config.baseBackgroundColor = .systemRed
        config.cornerStyle = .medium
        let btn = UIButton(configuration: config)
        btn.isHidden = true
        return btn
    }()

    // MARK: - Ciclo de Vida

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        configurarMenuDistritos()
        configurarInterfaz()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarResumen()
        actualizarEstadoMetodoPago()
    }

    private func configurarMenuDistritos() {
        let acciones = distritosLima.map { distrito in
            UIAction(title: distrito, state: (distrito == distritoSeleccionado) ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.distritoSeleccionado = distrito
                self.selectorDistritoButton.configuration?.title = "📍 Distrito: \(distrito) ▾"
                self.otroDistritoTextField.isHidden = (distrito != "Otro distrito")
                if distrito != "Otro distrito" {
                    self.otroDistritoTextField.text = ""
                }
                self.configurarMenuDistritos()
            }
        }
        selectorDistritoButton.menu = UIMenu(title: "Selecciona tu distrito", children: acciones)
    }

    private func configurarInterfaz() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        stackView.axis = .vertical
        stackView.spacing = 14
        stackView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stackView)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            stackView.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            stackView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -24)
        ])

        let tituloEditar = UILabel()
        tituloEditar.text = "Actualizar Ubicación"
        tituloEditar.font = .systemFont(ofSize: 16, weight: .bold)

        let tituloPagos = UILabel()
        tituloPagos.text = "Pagos Guardados (Core Data)"
        tituloPagos.font = .systemFont(ofSize: 16, weight: .bold)

        [
            tarjetaInfoLabel,
            tituloEditar,
            selectorDistritoButton,
            otroDistritoTextField,
            botonGuardarDatos,
            tituloPagos,
            metodoPagoLabel,
            botonEliminarPago
        ].forEach { stackView.addArrangedSubview($0) }

        botonGuardarDatos.addTarget(self, action: #selector(guardarDistrito), for: .touchUpInside)
        botonEliminarPago.addTarget(self, action: #selector(eliminarMetodoPago), for: .touchUpInside)

        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        view.addGestureRecognizer(tap)
    }

    // MARK: - Carga y Guardado

    private func cargarResumen() {
        Task {
            do {
                let resumen: ResumenPerfil = try await APIClient.shared.solicitar(endpoint: "/profile/summary")
                await MainActor.run {
                    self.resumenActual = resumen
                    self.renderizarResumen(resumen)

                    let distritoActual = resumen.usuario.distrito ?? "Miraflores"
                    if self.distritosLima.contains(distritoActual) {
                        self.distritoSeleccionado = distritoActual
                        self.selectorDistritoButton.configuration?.title = "📍 Distrito: \(distritoActual) ▾"
                        self.otroDistritoTextField.isHidden = true
                    } else {
                        self.distritoSeleccionado = "Otro distrito"
                        self.selectorDistritoButton.configuration?.title = "📍 Distrito: Otro distrito ▾"
                        self.otroDistritoTextField.isHidden = false
                        self.otroDistritoTextField.text = distritoActual
                    }
                    self.configurarMenuDistritos()
                }
            } catch {
                await MainActor.run {
                    self.tarjetaInfoLabel.text = "No se pudo cargar el perfil: \(error.localizedDescription)"
                }
            }
        }
    }

    private func renderizarResumen(_ resumen: ResumenPerfil) {
        tarjetaInfoLabel.text = """
        👤 \(resumen.usuario.nombreCompleto)
        📧 \(resumen.usuario.correo)
        📍 Distrito actual: \(resumen.usuario.distrito ?? "No definido")

        📊 Resumen de Actividad
        • Servicios completados: \(resumen.cantidadCompletados)
        • Inversión acumulada: S/ \(String(format: "%.2f", resumen.montoTotal))
        • Calificación: ⭐️ \(String(format: "%.1f", resumen.calificacionPromedio)) (\(resumen.totalResenas) reseñas)
        """
    }

    @objc private func guardarDistrito() {
        let distritoFinal: String
        if distritoSeleccionado == "Otro distrito" {
            let texto = otroDistritoTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !texto.isEmpty else {
                mostrarAlerta(titulo: "Distrito requerido", mensaje: "Escribe el nombre de tu distrito.")
                return
            }
            distritoFinal = texto
        } else {
            distritoFinal = distritoSeleccionado
        }

        botonGuardarDatos.isEnabled = false
        let payload = SolicitudActualizarPerfilUsuario(distrito: distritoFinal)

        Task {
            do {
                let usuarioActualizado: Usuario = try await APIClient.shared.solicitarConCuerpoEncodable(
                    endpoint: "/profile/me",
                    metodo: .put,
                    cuerpo: payload
                )

                // Sincronizar también en Core Data para que los filtros de búsqueda usen el nuevo distrito
                if let sesion = CoreDataStack.shared.obtenerSesionActual() {
                    CoreDataStack.shared.guardarSesion(token: sesion.token, usuario: usuarioActualizado)
                }

                await MainActor.run {
                    self.botonGuardarDatos.isEnabled = true
                    self.cargarResumen()
                    self.mostrarAlerta(titulo: "Datos Actualizados", mensaje: "Tu distrito se actualizó a \(usuarioActualizado.distrito ?? distritoFinal).")
                }
            } catch {
                await MainActor.run {
                    self.botonGuardarDatos.isEnabled = true
                    self.mostrarAlerta(titulo: "Error al actualizar", mensaje: error.localizedDescription)
                }
            }
        }
    }

    private func actualizarEstadoMetodoPago() {
        guard let sesion = CoreDataStack.shared.obtenerSesionActual() else { return }
        if let pago = CoreDataStack.shared.obtenerMetodoPagoGuardado(usuarioId: sesion.usuario.id) {
            metodoPagoLabel.text = "\(pago.etiquetaMostrar) (\(pago.titular))"
            botonEliminarPago.isHidden = false
        } else {
            metodoPagoLabel.text = "Sin método de pago guardado (se guardará automáticamente al confirmar tu próxima reserva)."
            botonEliminarPago.isHidden = true
        }
    }

    @objc private func eliminarMetodoPago() {
        guard let sesion = CoreDataStack.shared.obtenerSesionActual() else { return }
        CoreDataStack.shared.eliminarMetodoPago(usuarioId: sesion.usuario.id)
        actualizarEstadoMetodoPago()
    }

    private func mostrarAlerta(titulo: String, mensaje: String) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
    }
}
