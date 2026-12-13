import UIKit


final class DetalleSolicitudCuidadorViewController: UIViewController {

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

    private lazy var botonAceptar = crearBoton(titulo: "Aceptar Solicitud", simbolo: "checkmark.circle.fill", color: .cpAzul)
    private lazy var botonRechazar = crearBoton(titulo: "Rechazar y Reembolsar", simbolo: "xmark.circle.fill", color: .cpDurazno)
    private lazy var botonIniciar = crearBoton(titulo: "Iniciar Servicio", simbolo: "play.circle.fill", color: .cpAzul)
    private lazy var botonEnviarReporte = crearBoton(titulo: "Enviar Actualización al Dueño", simbolo: "bubble.left.fill", color: .cpAzul)
    private lazy var botonCompletar = crearBoton(titulo: "Finalizar y Liberar Pago", simbolo: "flag.checkered.circle.fill", color: .cpAzul)
    private lazy var botonCalendario = crearBoton(titulo: "Agendar en mi Calendario", simbolo: "calendar.badge.plus", color: .cpCielo)
    private lazy var botonNotificacion = crearBoton(titulo: "Recordarme 30 min antes", simbolo: "bell.badge.fill", color: .cpLila)
    private lazy var botonCalificarDueno = crearBoton(titulo: "Calificar al Dueño", simbolo: "star.fill", color: .cpAzul)

    init(solicitud: SolicitudServicio) {
        self.solicitud = solicitud
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Gestión del Servicio"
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
            botonAceptar,
            botonRechazar,
            botonIniciar,
            botonCalendario,
            botonNotificacion,
            botonEnviarReporte,
            botonCompletar,
            botonCalificarDueno,
            EstiloCP.tarjeta([EstiloCP.etiqueta("Bitácora de Seguimiento (Solo Texto)", .headline, .semibold), bitacoraStack])
        ].forEach { stackView.addArrangedSubview($0) }

        botonCalendario.addTarget(self, action: #selector(agendarEnCalendario), for: .touchUpInside)
        botonNotificacion.addTarget(self, action: #selector(programarNotificacionLocal), for: .touchUpInside)
        botonAceptar.addTarget(self, action: #selector(aceptarSolicitud), for: .touchUpInside)
        botonRechazar.addTarget(self, action: #selector(confirmarRechazo), for: .touchUpInside)
        botonIniciar.addTarget(self, action: #selector(iniciarServicio), for: .touchUpInside)
        botonEnviarReporte.addTarget(self, action: #selector(mostrarModalReporte), for: .touchUpInside)
        botonCompletar.addTarget(self, action: #selector(confirmarFinalizacion), for: .touchUpInside)
        botonCalificarDueno.addTarget(self, action: #selector(mostrarModalCalificar), for: .touchUpInside)
    }

    private func actualizarVistaSegunEstado() {
        let servicioTxt = TipoServicio(rawValue: solicitud.tipoServicio)?.tituloMostrar ?? solicitud.tipoServicio
        let ganancia = solicitud.gananciaCuidador ?? (solicitud.subtotal * 0.85)
        let estadoPagoActual = solicitud.estadoPago ?? (solicitud.estaPagado ? .liberado : .reembolsado)
        let activoParaAgenda = (solicitud.estado == .aceptado || solicitud.estado == .enCurso)
        botonCalendario.isHidden = !activoParaAgenda
        botonNotificacion.isHidden = !activoParaAgenda

        EstiloCP.vaciar(resumenStack)
        [
            EstiloCP.estado(solicitud.estado, mascota: solicitud.nombreMascota ?? "la mascota", servicio: servicioTxt),
            EstiloCP.tarjeta([
                EstiloCP.etiqueta("Tu ganancia neta (85%)", .subheadline),
                EstiloCP.etiqueta(String(format: "S/ %.2f", ganancia), .largeTitle, .bold),
                EstiloCP.etiqueta("\(String(format: "Total cliente: S/ %.2f", solicitud.subtotal)). \(estadoPagoActual.tituloMostrar).", .footnote)
            ], color: .cpMenta),
            EstiloCP.tarjeta([
                EstiloCP.filaInfo("person.fill", "Dueño", solicitud.nombreDueno ?? "-"),
                EstiloCP.filaInfo("calendar", "Fecha programada", "\(solicitud.fechaProgramada ?? "-") (\(solicitud.horas)h)"),
                EstiloCP.filaInfo("note.text", "Indicaciones del dueño", solicitud.notas?.isEmpty == false ? solicitud.notas! : "Ninguna")
            ])
        ].forEach { resumenStack.addArrangedSubview($0) }

        botonAceptar.isHidden = (solicitud.estado != .pendiente)
        botonRechazar.isHidden = (solicitud.estado != .pendiente)
        botonIniciar.isHidden = (solicitud.estado != .aceptado)
        botonEnviarReporte.isHidden = (solicitud.estado != .enCurso)
        botonCompletar.isHidden = (solicitud.estado != .enCurso)
        botonCalificarDueno.isHidden = (solicitud.estado != .completado)
    }

    private func cargarActualizaciones() {
        Task {
            do {
                let lista: [ActualizacionServicio] = try await APIClient.shared.solicitar(
                    endpoint: "/requests/\(solicitud.id)/updates"
                )
                await MainActor.run {
                    EstiloCP.bitacora(self.bitacoraStack, mensajes: lista.map { $0.mensaje },
                                      vacio: "Aún no has enviado reportes de texto en este servicio.")
                }
            } catch {
                await MainActor.run {
                    EstiloCP.bitacora(self.bitacoraStack, mensajes: [], vacio: "No se pudo cargar la bitácora.")
                }
            }
        }
    }

    // MARK: - Transiciones de Estado

    @objc private func aceptarSolicitud() {
        cambiarEstado(a: .aceptado, mensajeExito: "Solicitud aceptada. El pago del dueño sigue asegurado en garantía.")
    }

    @objc private func confirmarRechazo() {
        let alerta = UIAlertController(
            title: "¿Rechazar solicitud?",
            message: "El pago retenido se reembolsará automáticamente al dueño.",
            preferredStyle: .alert
        )
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Sí, rechazar", style: .destructive) { [weak self] _ in
            self?.cambiarEstado(a: .rechazado, mensajeExito: "Solicitud rechazada y pago reembolsado al dueño.")
        })
        present(alerta, animated: true)
    }

    @objc private func iniciarServicio() {
        cambiarEstado(a: .enCurso, mensajeExito: "Servicio iniciado. Ya puedes enviar actualizaciones de texto al dueño.")
    }

    @objc private func confirmarFinalizacion() {
        let alerta = UIAlertController(
            title: "¿Finalizar servicio?",
            message: "Al completar el servicio se liberará tu ganancia directamente a tu cuenta.",
            preferredStyle: .alert
        )
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Finalizar Servicio", style: .default) { [weak self] _ in
            self?.cambiarEstado(a: .completado, mensajeExito: "¡Servicio completado! El pago ha sido liberado.")
        })
        present(alerta, animated: true)
    }

    private func cambiarEstado(a nuevoEstado: EstadoSolicitud, mensajeExito: String) {
        Task {
            do {
                let resp: RespuestaEstadoSolicitud = try await APIClient.shared.solicitar(
                    endpoint: "/requests/\(solicitud.id)/status",
                    metodo: .patch,
                    parametros: ["estado": nuevoEstado.rawValue]
                )
                await MainActor.run {
                    self.solicitud = self.solicitud.aplicando(resp)
                    self.actualizarVistaSegunEstado()
                    self.alActualizarSolicitud?()
                    self.mostrarAlerta(titulo: "Actualizado", mensaje: mensajeExito)
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Enviar Reporte de Texto (En Curso)

    @objc private func mostrarModalReporte() {
        let alerta = UIAlertController(
            title: "Nueva Actualización",
            message: "Escribe un reporte breve para el dueño (ej. 'Ya salimos al parque, tomó agua y está tranquilo').",
            preferredStyle: .alert
        )
        alerta.addTextField { $0.placeholder = "Escribe tu mensaje aquí..." }
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Enviar", style: .default) { [weak self] _ in
            guard let self = self,
                  let mensaje = alerta.textFields?[0].text?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !mensaje.isEmpty else { return }
            self.enviarReporte(mensaje: mensaje)
        })
        present(alerta, animated: true)
    }

    private func enviarReporte(mensaje: String) {
        Task {
            do {
                let _: ActualizacionServicio = try await APIClient.shared.solicitar(
                    endpoint: "/requests/\(solicitud.id)/updates",
                    metodo: .post,
                    parametros: ["mensaje": mensaje]
                )
                await MainActor.run {
                    self.cargarActualizaciones()
                    self.alActualizarSolicitud?()
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "No se pudo enviar", mensaje: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Calificar al Dueño

    @objc private func mostrarModalCalificar() {
        let alerta = UIAlertController(title: "Calificar al Dueño", message: "Elige una puntuación del 1 al 5", preferredStyle: .alert)
        alerta.addTextField {
            $0.placeholder = "Estrellas (1 a 5)"
            $0.keyboardType = .numberPad
            $0.text = "5"
        }
        alerta.addTextField { $0.placeholder = "Comentario sobre el dueño o su perro (opcional)" }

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
                    self.botonCalificarDueno.isHidden = true
                    self.mostrarAlerta(titulo: "¡Gracias!", mensaje: "Tu calificación fue registrada.")
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "Aviso", mensaje: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Helpers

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


    
    // MARK: - EventKit y UserNotifications (Cuidador)

    @objc private func agendarEnCalendario() {
        let fechaInicio = obtenerFechaProgramadaDate() ?? Date().addingTimeInterval(3600)
        AgendaHelper.agendarEnCalendario(
            desde: self,
            titulo: "Servicio CuidaPata: \(solicitud.nombreMascota ?? "Perro") (Dueño: \(solicitud.nombreDueno ?? "-"))",
            notas: "Tipo: \(solicitud.tipoServicio)\nIndicaciones: \(solicitud.notas ?? "Ninguna")",
            fechaInicio: fechaInicio,
            horas: solicitud.horas
        )
    }

    @objc private func programarNotificacionLocal() {
        let fecha = obtenerFechaProgramadaDate() ?? Date()
        AgendaHelper.programarNotificacion(
            desde: self,
            identificador: "cuidapata_cuidador_\(solicitud.id)",
            titulo: "Servicio CuidaPata Próximo",
            cuerpo: "Tienes un servicio con \(solicitud.nombreMascota ?? "un perro") (Dueño: \(solicitud.nombreDueno ?? "-")).",
            fechaServicio: fecha
        )
    }

    private func obtenerFechaProgramadaDate() -> Date? {
        guard let iso = solicitud.fechaProgramadaISO else { return nil }
        return ISO8601DateFormatter().date(from: iso)
    }

}
