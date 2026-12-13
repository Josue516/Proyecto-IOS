import UIKit

final class PerfilDuenoViewController: UIViewController {

    private var resumenActual: ResumenPerfil?

    private var distritoSeleccionado: String = "Miraflores"

    // MARK: - Elementos UI

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    private let resumenStack: UIStackView = {
        let st = UIStackView()
        st.axis = .vertical
        st.spacing = 12
        return st
    }()

    private lazy var selectorDistritoButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.title = "Distrito: Miraflores ▾"
        config.image = UIImage(systemName: "mappin.and.ellipse")
        config.imagePadding = 6
        config.baseForegroundColor = .label
        config.baseBackgroundColor = .systemBackground
        config.cornerStyle = .capsule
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
        config.baseBackgroundColor = .cuidaPataVerde // #2E9E6B
        config.cornerStyle = .capsule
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
        config.cornerStyle = .capsule
        let btn = UIButton(configuration: config)
        btn.isHidden = true
        return btn
    }()

    // MARK: - Ciclo de Vida

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .cpFondo
        configurarMenuDistritos()
        configurarInterfaz()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarResumen()
        actualizarEstadoMetodoPago()
    }

    private func configurarMenuDistritos() {
        selectorDistritoButton.menu = DistritoHelper.construirMenu(seleccionado: distritoSeleccionado) { [weak self] distrito in
            guard let self else { return }
            self.distritoSeleccionado = distrito
            self.selectorDistritoButton.configuration?.title = "Distrito: \(distrito) ▾"
            self.otroDistritoTextField.isHidden = (distrito != "Otro distrito")
            if distrito != "Otro distrito" { self.otroDistritoTextField.text = "" }
            self.configurarMenuDistritos()
        }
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

        metodoPagoLabel.font = .cp(.subheadline)
        [
            resumenStack,
            EstiloCP.tarjeta([EstiloCP.etiqueta("Tu ubicación", .headline, .semibold),
                              selectorDistritoButton, otroDistritoTextField, botonGuardarDatos]),
            EstiloCP.tarjeta([EstiloCP.etiqueta("Método de pago", .headline, .semibold),
                              metodoPagoLabel, botonEliminarPago])
        ].forEach { stackView.addArrangedSubview($0) }

        let recarga = UIRefreshControl()
        recarga.addAction(UIAction { [weak self] _ in
            self?.cargarResumen()
        }, for: .valueChanged)
        scrollView.refreshControl = recarga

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
                    self.scrollView.refreshControl?.endRefreshing()
                    self.resumenActual = resumen
                    self.renderizarResumen(resumen)

                    let distritoActual = resumen.usuario.distrito ?? "Miraflores"
                    if DistritoHelper.esPredefinido(distritoActual) {
                        self.distritoSeleccionado = distritoActual
            self.selectorDistritoButton.configuration?.title = "Distrito: \(distritoActual) ▾"
                        self.otroDistritoTextField.isHidden = true
                    } else {
                        self.distritoSeleccionado = "Otro distrito"
                        self.selectorDistritoButton.configuration?.title = "Distrito: Otro distrito ▾"
                        self.otroDistritoTextField.isHidden = false
                        self.otroDistritoTextField.text = distritoActual
                    }
                    self.configurarMenuDistritos()
                }
            } catch {
                await MainActor.run {
                    self.scrollView.refreshControl?.endRefreshing()
                    self.mostrarEnResumen([EstiloCP.tarjeta(
                        [EstiloCP.etiqueta("No se pudo cargar el perfil: \(error.localizedDescription)")], color: .cpDurazno)])
                }
            }
        }
    }

    private func mostrarEnResumen(_ vistas: [UIView]) {
        resumenStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        vistas.forEach { resumenStack.addArrangedSubview($0) }
    }

    private func renderizarResumen(_ resumen: ResumenPerfil) {
        mostrarEnResumen([
            EstiloCP.encabezado(nombre: resumen.usuario.nombreCompleto, correo: resumen.usuario.correo,
                                detalle: "Distrito: \(resumen.usuario.distrito ?? "No definido")"),
            EstiloCP.fila([
                EstiloCP.dato(icono: "checkmark.seal.fill", valor: "\(resumen.cantidadCompletados)",
                              titulo: "Servicios", detalle: "Completados", color: .cpMenta),
                EstiloCP.dato(icono: "creditcard.fill", valor: String(format: "S/ %.0f", resumen.montoTotal),
                              titulo: "Invertido", detalle: String(format: "S/ %.2f", resumen.montoTotal), color: .cpDurazno),
                EstiloCP.dato(icono: "star.fill", valor: String(format: "%.1f", resumen.calificacionPromedio),
                              titulo: "Nota", detalle: "\(resumen.totalResenas) reseñas", color: .cpLila)
            ])
        ])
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


}

