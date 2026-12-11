import UIKit
import EventKit
import UserNotifications


final class DetalleSolicitudCuidadorViewController: UIViewController {

    private var solicitud: SolicitudServicio
    var alActualizarSolicitud: (() -> Void)?

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    private let resumenLabel: UILabel = {
        let l = UILabel()
        l.numberOfLines = 0
        l.font = .systemFont(ofSize: 15)
        return l
    }()

    private let bitacoraLabel: UILabel = {
        let l = UILabel()
        l.numberOfLines = 0
        l.font = .systemFont(ofSize: 14)
        l.textColor = .secondaryLabel
        return l
    }()

    private lazy var botonAceptar = crearBoton(titulo: "✅ Aceptar Solicitud", color: UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0))
    private lazy var botonRechazar = crearBoton(titulo: "❌ Rechazar y Reembolsar", color: .systemRed)
    private lazy var botonIniciar = crearBoton(titulo: "▶️ Iniciar Servicio (En Curso)", color: .systemBlue)
    private lazy var botonEnviarReporte = crearBoton(titulo: "💬 Enviar Actualización al Dueño", color: .systemIndigo)
    private lazy var botonCompletar = crearBoton(titulo: "🏁 Finalizar y Liberar Pago", color: UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0))
    private lazy var botonCalendario = crearBoton(titulo: "📅 Agendar en mi Calendario", color: .systemBlue)
    private lazy var botonNotificacion = crearBoton(titulo: "🔔 Recordarme 30 min antes", color: .systemIndigo)
    private lazy var botonCalificarDueno = crearBoton(titulo: "⭐️ Calificar al Dueño", color: .systemOrange)

    init(solicitud: SolicitudServicio) {
        self.solicitud = solicitud
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Gestión del Servicio"
        view.backgroundColor = .systemBackground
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

        let tituloBitacora = UILabel()
        tituloBitacora.text = "Bitácora de Seguimiento (Solo Texto)"
        tituloBitacora.font = .systemFont(ofSize: 16, weight: .bold)

        [
            resumenLabel,
            botonAceptar,
            botonRechazar,
            botonIniciar,
            botonCalendario,
            botonNotificacion,
            botonEnviarReporte,
            botonCompletar,
            botonCalificarDueno,
            tituloBitacora,
            bitacoraLabel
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

        resumenLabel.text = """
        Estado: \(solicitud.estado.tituloMostrar)
        Perro: \(solicitud.nombreMascota ?? "-")
        Dueño: \(solicitud.nombreDueno ?? "-")
        Servicio: \(servicioTxt) (\(solicitud.horas)h)
        Fecha programada: \(solicitud.fechaProgramada ?? "-")
        Total cliente: S/ \(String(format: "%.2f", solicitud.subtotal))
        Tu ganancia neta (85%): S/ \(String(format: "%.2f", ganancia))
        Estado de pago: \(estadoPagoActual.tituloMostrar)
        Indicaciones del dueño: \(solicitud.notas?.isEmpty == false ? solicitud.notas! : "Ninguna")
        """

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
                    if lista.isEmpty {
                        self.bitacoraLabel.text = "Aún no has enviado reportes de texto en este servicio."
                    } else {
                        self.bitacoraLabel.text = lista.map { "• \($0.mensaje)" }.joined(separator: "\n\n")
                    }
                }
            } catch {
                await MainActor.run {
                    self.bitacoraLabel.text = "No se pudo cargar la bitácora."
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
                    self.solicitud = SolicitudServicio(
                        id: self.solicitud.id,
                        duenoId: self.solicitud.duenoId,
                        cuidadorId: self.solicitud.cuidadorId,
                        mascotaId: self.solicitud.mascotaId,
                        nombreDueno: self.solicitud.nombreDueno,
                        nombreCuidador: self.solicitud.nombreCuidador,
                        nombreMascota: self.solicitud.nombreMascota,
                        especieMascota: self.solicitud.especieMascota,
                        tipoServicio: self.solicitud.tipoServicio,
                        fechaProgramada: self.solicitud.fechaProgramada,
                        fechaProgramadaISO: self.solicitud.fechaProgramadaISO,
                        horas: self.solicitud.horas,
                        tarifaHora: self.solicitud.tarifaHora,
                        subtotal: self.solicitud.subtotal,
                        comisionPlataforma: self.solicitud.comisionPlataforma,
                        gananciaCuidador: self.solicitud.gananciaCuidador,
                        estado: resp.estado,
                        estaPagado: resp.estaPagado ?? self.solicitud.estaPagado,
                        estadoPago: resp.estadoPago ?? self.solicitud.estadoPago,
                        notas: self.solicitud.notas,
                        ultimaActualizacionTexto: self.solicitud.ultimaActualizacionTexto
                    )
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

    private func crearBoton(titulo: String, color: UIColor) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.title = titulo
        config.baseBackgroundColor = color
        config.cornerStyle = .medium
        config.buttonSize = .large
        return UIButton(configuration: config)
    }

    @objc private func cerrar() {
        dismiss(animated: true)
    }

    private func mostrarAlerta(titulo: String, mensaje: String) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
    }
    
    // MARK: - EventKit y UserNotifications (Cuidador)

    @objc private func agendarEnCalendario() {
        let store = EKEventStore()
        let manejadorPermiso: (Bool, Error?) -> Void = { [weak self] concedido, _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                guard concedido else {
                    self.mostrarAlerta(titulo: "Permiso denegado", mensaje: "Activa el permiso de Calendario en Ajustes.")
                    return
                }
                let evento = EKEvent(eventStore: store)
                evento.title = "Servicio CuidaPata: \(self.solicitud.nombreMascota ?? "Perro") (Dueño: \(self.solicitud.nombreDueno ?? "-"))"
                evento.notes = "Tipo: \(self.solicitud.tipoServicio)\nIndicaciones: \(self.solicitud.notas ?? "Ninguna")"

                let fechaInicio = self.obtenerFechaProgramadaDate() ?? Date().addingTimeInterval(3600)
                evento.startDate = fechaInicio
                evento.endDate = fechaInicio.addingTimeInterval(TimeInterval(self.solicitud.horas * 3600))
                evento.calendar = store.defaultCalendarForNewEvents

                do {
                    try store.save(evento, span: .thisEvent)
                    self.mostrarAlerta(titulo: "Agendado", mensaje: "El servicio se guardó en tu calendario de iOS.")
                } catch {
                    self.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
                }
            }
        }

        if #available(iOS 17.0, *) {
            store.requestFullAccessToEvents(completion: manejadorPermiso)
        } else {
            store.requestAccess(to: .event, completion: manejadorPermiso)
        }
    }

    @objc private func programarNotificacionLocal() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { [weak self] concedido, _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                guard concedido else {
                    self.mostrarAlerta(titulo: "Notificaciones desactivadas", mensaje: "Habilita las notificaciones en Ajustes.")
                    return
                }

                let contenido = UNMutableNotificationContent()
                contenido.title = "🐾 Servicio CuidaPata Próximo"
                contenido.body = "Tienes un servicio con \(self.solicitud.nombreMascota ?? "un perro") (Dueño: \(self.solicitud.nombreDueno ?? "-"))."
                contenido.sound = .default

                let fechaServicio = self.obtenerFechaProgramadaDate() ?? Date()
                let segundosHastaAlerta = max(10, fechaServicio.timeIntervalSinceNow - 1800)

                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: segundosHastaAlerta, repeats: false)
                let request = UNNotificationRequest(identifier: "cuidapata_cuidador_\(self.solicitud.id)", content: contenido, trigger: trigger)

                center.add(request) { error in
                    DispatchQueue.main.async {
                        if let error = error {
                            self.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
                        } else {
                            let texto = segundosHastaAlerta <= 15
                                ? "Recordatorio de prueba programado en 10 segundos."
                                : "Te avisaremos 30 minutos antes del servicio."
                            self.mostrarAlerta(titulo: "Recordatorio Listo", mensaje: texto)
                        }
                    }
                }
            }
        }
    }

    private func obtenerFechaProgramadaDate() -> Date? {
        guard let iso = solicitud.fechaProgramadaISO else { return nil }
        return ISO8601DateFormatter().date(from: iso)
    }

}
