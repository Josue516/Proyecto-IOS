import UIKit
import EventKit
import UserNotifications

/// Funciones compartidas de calendario y notificaciones locales para las pantallas de detalle de servicio.
enum AgendaHelper {

    // MARK: - Calendario

    static func agendarEnCalendario(
        desde viewController: UIViewController,
        titulo: String,
        notas: String,
        fechaInicio: Date,
        horas: Int
    ) {
        let store = EKEventStore()
        let manejador: (Bool, Error?) -> Void = { concedido, _ in
            DispatchQueue.main.async {
                guard concedido else {
                    viewController.mostrarAlerta(titulo: "Permiso denegado", mensaje: "Activa el permiso de Calendario en Ajustes.")
                    return
                }
                let evento = EKEvent(eventStore: store)
                evento.title = titulo
                evento.notes = notas
                evento.startDate = fechaInicio
                evento.endDate = fechaInicio.addingTimeInterval(TimeInterval(horas * 3600))
                evento.calendar = store.defaultCalendarForNewEvents

                do {
                    try store.save(evento, span: .thisEvent)
                    viewController.mostrarAlerta(titulo: "Agendado", mensaje: "El servicio se guardó en tu calendario de iOS.")
                } catch {
                    viewController.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
                }
            }
        }

        if #available(iOS 17.0, *) {
            store.requestFullAccessToEvents(completion: manejador)
        } else {
            store.requestAccess(to: .event, completion: manejador)
        }
    }

    // MARK: - Notificación Local

    static func programarNotificacion(
        desde viewController: UIViewController,
        identificador: String,
        titulo: String,
        cuerpo: String,
        fechaServicio: Date
    ) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { concedido, _ in
            DispatchQueue.main.async {
                guard concedido else {
                    viewController.mostrarAlerta(titulo: "Notificaciones desactivadas", mensaje: "Habilita las notificaciones en Ajustes.")
                    return
                }

                let contenido = UNMutableNotificationContent()
                contenido.title = titulo
                contenido.body = cuerpo
                contenido.sound = .default

                let segundos = max(10, fechaServicio.timeIntervalSinceNow - 1800)
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: segundos, repeats: false)
                let request = UNNotificationRequest(identifier: identificador, content: contenido, trigger: trigger)

                center.add(request) { error in
                    DispatchQueue.main.async {
                        if let error = error {
                            viewController.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
                        } else {
                            let mensaje = segundos <= 15
                                ? "Recordatorio de prueba programado en 10 segundos."
                                : "Te avisaremos 30 minutos antes del servicio."
                            viewController.mostrarAlerta(titulo: "Recordatorio Listo", mensaje: mensaje)
                        }
                    }
                }
            }
        }
    }
}
