import UIKit

final class SolicitarServicioViewController: UIViewController {

    private let cuidador: CuidadorDetalle
    private var mascotas: [Mascota] = []
    private var mascotaSeleccionadaIndex = 0
    private var horasEstimadas = 2

    // MARK: - Elementos UI

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    private let resumenCuidadorLabel: UILabel = {
        let l = UILabel()
        l.numberOfLines = 0
        l.font = .systemFont(ofSize: 16, weight: .semibold)
        return l
    }()

    private let selectorMascotaSegment: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["Cargando mascotas..."])
        sc.selectedSegmentIndex = 0
        return sc
    }()

    private let selectorServicioSegment: UISegmentedControl = {
        let sc = UISegmentedControl(items: TipoServicio.allCases.map { $0.tituloMostrar })
        sc.selectedSegmentIndex = 0
        return sc
    }()

    private let datePicker: UIDatePicker = {
        let dp = UIDatePicker()
        dp.datePickerMode = .dateAndTime
        dp.preferredDatePickerStyle = .compact
        dp.minimumDate = Date().addingTimeInterval(1800) // Mínimo 30 min a futuro
        dp.locale = Locale(identifier: "es_PE")
        return dp
    }()

    private let horasLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 15, weight: .medium)
        return l
    }()

    private let horasStepper: UIStepper = {
        let st = UIStepper()
        st.minimumValue = 1
        st.maximumValue = 24
        st.value = 2
        return st
    }()

    private let notasTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "Indicaciones especiales (alergias, horarios, etc.)"
        tf.borderStyle = .roundedRect
        tf.heightAnchor.constraint(equalToConstant: 44).isActive = true
        return tf
    }()

    private let totalPagarLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 20, weight: .bold)
        l.textColor = .systemTeal
        l.textAlignment = .center
        return l
    }()

    private let botonEnviar: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Confirmar Solicitud"
        config.baseBackgroundColor = .systemTeal
        config.cornerStyle = .medium
        config.buttonSize = .large
        return UIButton(configuration: config)
    }()

    // MARK: - Inicialización

    init(cuidador: CuidadorDetalle) {
        self.cuidador = cuidador
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Solicitar Servicio"
        view.backgroundColor = .systemBackground
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Cerrar", style: .plain, target: self, action: #selector(cerrarModal))

        configurarInterfaz()
        actualizarCalculoTotal()
        cargarMascotas()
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

        resumenCuidadorLabel.text = "Cuidador: \(cuidador.nombreCompleto ?? "Cuidador")\nTarifa base: S/ \(String(format: "%.2f", cuidador.tarifaHora)) por hora"

        let filaFecha = crearFilaEtiqueta(titulo: "Fecha y hora:", vistaDerecha: datePicker)
        let filaHoras = crearFilaEtiqueta(titulo: "Duración:", vistaDerecha: crearStackHoras())

        [
            resumenCuidadorLabel,
            crearTituloSeccion("1. Selecciona tu mascota"),
            selectorMascotaSegment,
            crearTituloSeccion("2. Tipo de servicio"),
            selectorServicioSegment,
            crearTituloSeccion("3. Horario"),
            filaFecha,
            filaHoras,
            crearTituloSeccion("4. Notas para el cuidador"),
            notasTextField,
            totalPagarLabel,
            botonEnviar
        ].forEach { stackView.addArrangedSubview($0) }

        horasStepper.addTarget(self, action: #selector(cambioHoras), for: .valueChanged)
        selectorMascotaSegment.addTarget(self, action: #selector(cambioMascota), for: .valueChanged)
        botonEnviar.addTarget(self, action: #selector(enviarSolicitud), for: .touchUpInside)

        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        view.addGestureRecognizer(tap)
    }

    private func crearStackHoras() -> UIStackView {
        let st = UIStackView(arrangedSubviews: [horasLabel, horasStepper])
        st.axis = .horizontal
        st.spacing = 10
        return st
    }

    private func crearFilaEtiqueta(titulo: String, vistaDerecha: UIView) -> UIStackView {
        let label = UILabel()
        label.text = titulo
        label.font = .systemFont(ofSize: 15)
        let st = UIStackView(arrangedSubviews: [label, vistaDerecha])
        st.axis = .horizontal
        st.alignment = .center
        return st
    }

    private func crearTituloSeccion(_ texto: String) -> UILabel {
        let l = UILabel()
        l.text = texto
        l.font = .systemFont(ofSize: 14, weight: .bold)
        l.textColor = .secondaryLabel
        return l
    }

    // MARK: - Lógica y Red

    private func cargarMascotas() {
        Task {
            do {
                let lista: [Mascota] = try await APIClient.shared.solicitar(endpoint: "/pets")
                await MainActor.run {
                    self.mascotas = lista
                    self.selectorMascotaSegment.removeAllSegments()
                    if lista.isEmpty {
                        self.selectorMascotaSegment.insertSegment(withTitle: "Sin mascotas registradas", at: 0, animated: false)
                        self.selectorMascotaSegment.isEnabled = false
                        self.botonEnviar.isEnabled = false
                    } else {
                        for (index, m) in lista.enumerated() {
                            self.selectorMascotaSegment.insertSegment(withTitle: m.nombre, at: index, animated: false)
                        }
                        self.selectorMascotaSegment.selectedSegmentIndex = 0
                        self.mascotaSeleccionadaIndex = 0
                    }
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "Error", mensaje: "No se pudieron cargar tus mascotas: \(error.localizedDescription)")
                }
            }
        }
    }

    @objc private func cambioMascota() {
        mascotaSeleccionadaIndex = selectorMascotaSegment.selectedSegmentIndex
    }

    @objc private func cambioHoras() {
        horasEstimadas = Int(horasStepper.value)
        actualizarCalculoTotal()
    }

    private func actualizarCalculoTotal() {
        horasLabel.text = "\(horasEstimadas) \(horasEstimadas == 1 ? "hora" : "horas")"
        let total = cuidador.tarifaHora * Double(horasEstimadas)
        totalPagarLabel.text = String(format: "Total estimado: S/ %.2f", total)
    }

    @objc private func enviarSolicitud() {
        guard !mascotas.isEmpty else {
            mostrarAlerta(titulo: "Registra un perro", mensaje: "Ve a la pestaña 'Mascotas' para agregar uno antes de solicitar un servicio.")
            return
        }

        guard let sesion = CoreDataStack.shared.obtenerSesionActual() else { return }
        let total = cuidador.tarifaHora * Double(horasEstimadas)

        if let metodoGuardado = CoreDataStack.shared.obtenerMetodoPagoGuardado(usuarioId: sesion.usuario.id) {
            let alerta = UIAlertController(
                title: "Confirmar Reserva y Pago",
                message: String(format: "Total: S/ %.2f\nMétodo guardado: %@\n\nEl pago quedará retenido en garantía y se reembolsará automáticamente si el cuidador rechaza o cancelas antes del inicio.", total, metodoGuardado.etiquetaMostrar),
                preferredStyle: .alert
            )
            alerta.addAction(UIAlertAction(title: "Pagar y Enviar", style: .default) { [weak self] _ in
                self?.ejecutarCreacionSolicitud()
            })
            alerta.addAction(UIAlertAction(title: "Cambiar método", style: .default) { [weak self] _ in
                self?.mostrarFormularioMetodoPago(usuarioId: sesion.usuario.id, total: total)
            })
            alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
            present(alerta, animated: true)
        } else {
            mostrarFormularioMetodoPago(usuarioId: sesion.usuario.id, total: total)
        }
    }

    private func mostrarFormularioMetodoPago(usuarioId: Int, total: Double) {
        let alerta = UIAlertController(
            title: "Método de Pago en Garantía",
            message: String(format: "Monto a retener: S/ %.2f. Se guardará este método para tus próximas reservas.", total),
            preferredStyle: .alert
        )
        alerta.addTextField { $0.placeholder = "Titular (ej. Josué Medina)" }
        alerta.addTextField {
            $0.placeholder = "Últimos 4 dígitos tarjeta o N° Yape"
            $0.keyboardType = .numberPad
        }

        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Guardar y Solicitar", style: .default) { [weak self] _ in
            let titular = alerta.textFields?[0].text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Usuario CuidaPata"
            let numero = alerta.textFields?[1].text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "4242"
            let sufijo = String(numero.suffix(4))
            let etiqueta = numero.count >= 9 ? "Yape • \(numero)" : "Tarjeta •••• \(sufijo.isEmpty ? "4242" : sufijo)"
            let tipo = numero.count >= 9 ? "billetera" : "tarjeta"

            CoreDataStack.shared.guardarMetodoPago(
                usuarioId: usuarioId,
                tipoMetodo: tipo,
                etiquetaMostrar: etiqueta,
                titular: titular.isEmpty ? "Usuario CuidaPata" : titular
            )
            self?.ejecutarCreacionSolicitud()
        })
        present(alerta, animated: true)
    }

    private func ejecutarCreacionSolicitud() {
        let mascota = mascotas[mascotaSeleccionadaIndex]
        let servicio = TipoServicio.allCases[selectorServicioSegment.selectedSegmentIndex]

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime]
        let fechaISO = isoFormatter.string(from: datePicker.date)

        let payload = SolicitudCrearServicio(
            cuidadorId: cuidador.usuarioId,
            mascotaId: mascota.id,
            tipoServicio: servicio.rawValue,
            fechaProgramada: fechaISO,
            horas: horasEstimadas,
            notas: notasTextField.text ?? ""
        )

        botonEnviar.isEnabled = false

        Task {
            do {
                let _: RespuestaCrearSolicitud = try await APIClient.shared.solicitarConCuerpoEncodable(
                    endpoint: "/requests",
                    metodo: .post,
                    cuerpo: payload
                )
                await MainActor.run {
                    let alerta = UIAlertController(
                        title: "¡Solicitud Enviada!",
                        message: "Tu pago quedó retenido en garantía mientras \(self.cuidador.nombreCompleto ?? "el cuidador") confirma el servicio.",
                        preferredStyle: .alert
                    )
                    alerta.addAction(UIAlertAction(title: "Listo", style: .default) { _ in
                        self.dismiss(animated: true)
                    })
                    self.present(alerta, animated: true)
                }
            } catch {
                await MainActor.run {
                    self.botonEnviar.isEnabled = true
                    self.mostrarAlerta(titulo: "No se pudo enviar", mensaje: error.localizedDescription)
                }
            }
        }
    }


    @objc private func cerrarModal() {
        dismiss(animated: true)
    }

    private func mostrarAlerta(titulo: String, mensaje: String) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
    }
}
