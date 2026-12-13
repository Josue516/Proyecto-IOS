import UIKit

final class DetalleSolicitudDuenoViewController: UIViewController {

    private var solicitud: SolicitudServicio
    var alActualizarSolicitud: (() -> Void)?

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    private let resumenStack: UIStackView = {
        let st = UIStackView()
        st.axis = .vertical
        st.spacing = 12
        return st
    }()

    private let bitacoraStack: UIStackView = {
        let st = UIStackView()
        st.axis = .vertical
        st.spacing = 8
        return st
    }()

    private lazy var botonCalendario = crearBoton(titulo: "Agendar en Calendario", simbolo: "calendar.badge.plus", color: .cpCielo)
    private lazy var botonNotificacion = crearBoton(titulo: "Recordarme 30 min antes", simbolo: "bell.badge.fill", color: .cpLila)
    private lazy var botonCalificar = crearBoton(titulo: "Calificar al Cuidador", simbolo: "star.fill", color: .cpAzul)
    private lazy var botonCancelar = crearBoton(titulo: "Cancelar y Reembolsar", simbolo: "arrow.uturn.left.circle.fill", color: .cpDurazno)

    init(solicitud: SolicitudServicio) {
        self.solicitud = solicitud
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Detalle del Servicio"
        view.backgroundColor = .cpFondo
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Cerrar", style: .plain, target: self, action: #selector(cerrar))

        configurarInterfaz()
        actualizarVistaSegunEstado()
        cargarActualizaciones()
    }

    private func configurarInterfaz() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        stackView.axis = .vertical
        stackView.spacing = 12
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

        [
            resumenStack,
            botonCalendario,
            botonNotificacion,
            botonCalificar,
            botonCancelar,
            EstiloCP.tarjeta([EstiloCP.etiqueta("Actualizaciones del Cuidador", .headline, .semibold), bitacoraStack])
        ].forEach { stackView.addArrangedSubview($0) }

        botonCalendario.addTarget(self, action: #selector(agendarEnCalendario), for: .touchUpInside)
        botonNotificacion.addTarget(self, action: #selector(programarNotificacionLocal), for: .touchUpInside)
        botonCalificar.addTarget(self, action: #selector(mostrarModalCalificar), for: .touchUpInside)
        botonCancelar.addTarget(self, action: #selector(confirmarCancelacion), for: .touchUpInside)
    }

    private func actualizarVistaSegunEstado() {
        let servicioTxt = TipoServicio(rawValue: solicitud.tipoServicio)?.tituloMostrar ?? solicitud.tipoServicio
        let estadoPagoActual = solicitud.estadoPago ?? (solicitud.estaPagado ? .liberado : .reembolsado)

        EstiloCP.vaciar(resumenStack)
        [
            EstiloCP.estado(solicitud.estado, mascota: solicitud.nombreMascota ?? "tu mascota", servicio: servicioTxt),
            EstiloCP.tarjeta([
                EstiloCP.filaInfo("person.fill", "Cuidador", solicitud.nombreCuidador ?? "-"),
                EstiloCP.filaInfo("calendar", "Fecha", "\(solicitud.fechaProgramada ?? "-") (\(solicitud.horas)h)"),
                EstiloCP.filaInfo("note.text", "Notas", solicitud.notas?.isEmpty == false ? solicitud.notas! : "Ninguna")
            ]),
            EstiloCP.tarjeta([
                EstiloCP.etiqueta(String(format: "S/ %.2f", solicitud.subtotal), .title1, .bold),
                EstiloCP.etiqueta(estadoPagoActual.tituloMostrar, .subheadline)
            ], color: .cpMenta)
        ].forEach { resumenStack.addArrangedSubview($0) }

        let activoParaAgenda = (solicitud.estado == .aceptado || solicitud.estado == .enCurso)
        botonCalendario.isHidden = !activoParaAgenda
        botonNotificacion.isHidden = !activoParaAgenda

        botonCalificar.isHidden = (solicitud.estado != .completado)
        botonCancelar.isHidden = !(solicitud.estado == .pendiente || solicitud.estado == .aceptado)
    }

    private func cargarActualizaciones() {
        Task {
            do {
                let lista: [ActualizacionServicio] = try await APIClient.shared.solicitar(
                    endpoint: "/requests/\(solicitud.id)/updates"
                )
                await MainActor.run {
                    EstiloCP.bitacora(self.bitacoraStack, mensajes: lista.map { $0.mensaje },
                                      vacio: "Aún no hay mensajes de seguimiento para este servicio.")
                }
            } catch {
                await MainActor.run {
                    EstiloCP.bitacora(self.bitacoraStack, mensajes: [], vacio: "No se pudo cargar la bitácora.")
                }
            }
        }
    }

    // MARK: - EventKit (Calendario Nativo)

    @objc private func agendarEnCalendario() {
        let fechaInicio = obtenerFechaProgramadaDate() ?? Date().addingTimeInterval(3600)
        AgendaHelper.agendarEnCalendario(
            desde: self,
            titulo: "CuidaPata: \(solicitud.tipoServicio.capitalized) de \(solicitud.nombreMascota ?? "Perro")",
            notas: "Cuidador: \(solicitud.nombreCuidador ?? "-")\n\(solicitud.notas ?? "")",
            fechaInicio: fechaInicio,
            horas: solicitud.horas
        )
    }

    // MARK: - UserNotifications (Alerta Local)

    @objc private func programarNotificacionLocal() {
        let fecha = obtenerFechaProgramadaDate() ?? Date()
        AgendaHelper.programarNotificacion(
            desde: self,
            identificador: "cuidapata_req_\(solicitud.id)",
            titulo: "Recordatorio CuidaPata",
            cuerpo: "El servicio de \(solicitud.nombreMascota ?? "tu perro") con \(solicitud.nombreCuidador ?? "tu cuidador") comienza pronto.",
            fechaServicio: fecha
        )
    }

    // MARK: - Calificar Servicio

    @objc private func mostrarModalCalificar() {
        let alerta = UIAlertController(title: "Calificar Servicio", message: "Elige una puntuación del 1 al 5", preferredStyle: .alert)
        alerta.addTextField {
            $0.placeholder = "Estrellas (1 a 5)"
            $0.keyboardType = .numberPad
            $0.text = "5"
        }
        alerta.addTextField { $0.placeholder = "Comentario sobre el cuidador (opcional)" }

        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Enviar Calificación", style: .default) { [weak self] _ in
            guard let self = self,
                  let estrellas = Int(alerta.textFields?[0].text ?? "5"), (1...5).contains(estrellas) else {
                self?.mostrarAlerta(titulo: "Valor inválido", mensaje: "Ingresa un número entre 1 y 5.")
                return
            }
            let comentario = alerta.textFields?[1].text ?? ""
            self.enviarCalificacion(estrellas: estrellas, comentario: comentario)
        })
        present(alerta, animated: true)
    }

    private func enviarCalificacion(estrellas: Int, comentario: String) {
        let payload = SolicitudCalificacion(estrellas: estrellas, comentario: comentario)
        Task {
            do {
                let _: RespuestaCalificacion = try await APIClient.shared.solicitarConCuerpoEncodable(
                    endpoint: "/requests/\(solicitud.id)/rate",
                    metodo: .post,
                    cuerpo: payload
                )
                await MainActor.run {
                    self.botonCalificar.isHidden = true
                    self.mostrarAlerta(titulo: "¡Gracias por calificar!", mensaje: "Tu reseña ayuda a la comunidad CuidaPata.")
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "Aviso", mensaje: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Cancelar Solicitud (Reembolso Automático)

    @objc private func confirmarCancelacion() {
        let alerta = UIAlertController(
            title: "¿Cancelar solicitud?",
            message: "Tu pago retenido de S/ \(String(format: "%.2f", solicitud.subtotal)) será reembolsado automáticamente.",
            preferredStyle: .alert
        )
        alerta.addAction(UIAlertAction(title: "No", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Sí, cancelar", style: .destructive) { [weak self] _ in
            self?.cancelarEnServidor()
        })
        present(alerta, animated: true)
    }

    private func cancelarEnServidor() {
        Task {
            do {
                let _: RespuestaEstadoSolicitud = try await APIClient.shared.solicitar(
                    endpoint: "/requests/\(solicitud.id)/status",
                    metodo: .patch,
                    parametros: ["estado": EstadoSolicitud.cancelado.rawValue]
                )
                await MainActor.run {
                    self.alActualizarSolicitud?()
                    self.dismiss(animated: true)
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "No se pudo cancelar", mensaje: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Helpers

    private func obtenerFechaProgramadaDate() -> Date? {
        guard let iso = solicitud.fechaProgramadaISO else { return nil }
        return ISO8601DateFormatter().date(from: iso)
    }

    private func crearBoton(titulo: String, simbolo: String, color: UIColor) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.title = titulo
        config.image = UIImage(systemName: simbolo)
        config.imagePadding = 8
        config.imagePlacement = .leading
        EstiloCP.estilizar(&config, color: color)
        config.buttonSize = .large
        return UIButton(configuration: config)
    }

    @objc private func cerrar() {
        dismiss(animated: true)
    }


}
