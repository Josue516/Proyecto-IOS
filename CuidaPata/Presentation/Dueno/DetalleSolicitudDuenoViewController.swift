import UIKit
import EventKit
import UserNotifications

final class DetalleSolicitudDuenoViewController: UIViewController {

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

    private lazy var botonCalendario = crearBoton(titulo: "📅 Agendar en Calendario", color: .systemBlue)
    private lazy var botonNotificacion = crearBoton(titulo: "🔔 Recordarme 30 min antes", color: .systemIndigo)
    private lazy var botonCalificar = crearBoton(titulo: "⭐️ Calificar al Cuidador", color: .systemOrange)
    private lazy var botonCancelar = crearBoton(titulo: "Cancelar y Reembolsar", color: .systemRed)

    init(solicitud: SolicitudServicio) {
        self.solicitud = solicitud
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Detalle del Servicio"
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
        tituloBitacora.text = "Actualizaciones del Cuidador"
        tituloBitacora.font = .systemFont(ofSize: 16, weight: .bold)

        [
            resumenLabel,
            botonCalendario,
            botonNotificacion,
            botonCalificar,
            botonCancelar,
            tituloBitacora,
            bitacoraLabel
        ].forEach { stackView.addArrangedSubview($0) }

        botonCalendario.addTarget(self, action: #selector(agendarEnCalendario), for: .touchUpInside)
        botonNotificacion.addTarget(self, action: #selector(programarNotificacionLocal), for: .touchUpInside)
        botonCalificar.addTarget(self, action: #selector(mostrarModalCalificar), for: .touchUpInside)
        botonCancelar.addTarget(self, action: #selector(confirmarCancelacion), for: .touchUpInside)
    }

    private func actualizarVistaSegunEstado() {
        let servicioTxt = TipoServicio(rawValue: solicitud.tipoServicio)?.tituloMostrar ?? solicitud.tipoServicio
        let estadoPagoActual = solicitud.estadoPago ?? (solicitud.estaPagado ? .liberado : .reembolsado)

        resumenLabel.text = """
        Estado: \(solicitud.estado.tituloMostrar)
        Mascota: \(solicitud.nombreMascota ?? "-")
        Cuidador: \(solicitud.nombreCuidador ?? "-")
        Servicio: \(servicioTxt) (\(solicitud.horas)h)
        Fecha: \(solicitud.fechaProgramada ?? "-")
        Monto: S/ \(String(format: "%.2f", solicitud.subtotal))
        Estado de pago: \(estadoPagoActual.tituloMostrar)
        Notas: \(solicitud.notas?.isEmpty == false ? solicitud.notas! : "Ninguna")
        """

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
                    if lista.isEmpty {
                        self.bitacoraLabel.text = "Aún no hay mensajes de seguimiento para este servicio."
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

    // MARK: - EventKit (Calendario Nativo)

    @objc private func agendarEnCalendario() {
        let store = EKEventStore()
        let manejadorPermiso: (Bool, Error?) -> Void = { [weak self] concedido, _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if !concedido {
                    self.mostrarAlerta(titulo: "Permiso denegado", mensaje: "Activa el permiso de Calendario en Ajustes para agendar el servicio.")
                    return
                }
                let evento = EKEvent(eventStore: store)
                evento.title = "CuidaPata: \(self.solicitud.tipoServicio.capitalized) de \(self.solicitud.nombreMascota ?? "Perro")"
                evento.notes = "Cuidador: \(self.solicitud.nombreCuidador ?? "-")\n\(self.solicitud.notas ?? "")"

                let fechaInicio = self.obtenerFechaProgramadaDate() ?? Date().addingTimeInterval(3600)
                evento.startDate = fechaInicio
                evento.endDate = fechaInicio.addingTimeInterval(TimeInterval(self.solicitud.horas * 3600))
                evento.calendar = store.defaultCalendarForNewEvents

                do {
                    try store.save(evento, span: .thisEvent)
                    self.mostrarAlerta(titulo: "Agendado en Calendario", mensaje: "El servicio se guardó en tu calendario de iOS.")
                } catch {
                    self.mostrarAlerta(titulo: "Error de Calendario", mensaje: error.localizedDescription)
                }
            }
        }

        if #available(iOS 17.0, *) {
            store.requestFullAccessToEvents(completion: manejadorPermiso)
        } else {
            store.requestAccess(to: .event, completion: manejadorPermiso)
        }
    }

    // MARK: - UserNotifications (Alerta Local)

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
                contenido.title = "🐾 Recordatorio CuidaPata"
                contenido.body = "El servicio de \(self.solicitud.nombreMascota ?? "tu perro") con \(self.solicitud.nombreCuidador ?? "tu cuidador") comienza pronto."
                contenido.sound = .default

                let fechaServicio = self.obtenerFechaProgramadaDate() ?? Date()
                let segundosHastaAlerta = max(10, fechaServicio.timeIntervalSinceNow - 1800)

                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: segundosHastaAlerta, repeats: false)
                let request = UNNotificationRequest(identifier: "cuidapata_req_\(self.solicitud.id)", content: contenido, trigger: trigger)

                center.add(request) { error in
                    DispatchQueue.main.async {
                        if let error = error {
                            self.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
                        } else {
                            let mensaje = segundosHastaAlerta <= 15
                                ? "Recordatorio de prueba programado en 10 segundos."
                                : "Te avisaremos 30 minutos antes del inicio del servicio."
                            self.mostrarAlerta(titulo: "Recordatorio Listo", mensaje: mensaje)
                        }
                    }
                }
            }
        }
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
}
