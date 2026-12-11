import UIKit

final class SolicitudesCuidadorViewController: UIViewController {

    private var solicitudes: [SolicitudServicio] = []

    private let tablaSolicitudes: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.rowHeight = UITableView.automaticDimension
        tv.estimatedRowHeight = 115
        return tv
    }()

    private let refreshControl = UIRefreshControl()

    private let estadoVacioLabel: UILabel = {
        let l = UILabel()
        l.text = "Aún no tienes solicitudes de cuidado o paseo.\nAsegúrate de tener tu perfil activo y tarifas configuradas."
        l.textColor = .secondaryLabel
        l.textAlignment = .center
        l.numberOfLines = 0
        l.isHidden = true
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        configurarTabla()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarSolicitudes()
    }

    private func configurarTabla() {
        view.addSubview(tablaSolicitudes)
        view.addSubview(estadoVacioLabel)

        tablaSolicitudes.dataSource = self
        tablaSolicitudes.delegate = self
        tablaSolicitudes.register(SolicitudCuidadorCelda.self, forCellReuseIdentifier: SolicitudCuidadorCelda.identificador)
        tablaSolicitudes.refreshControl = refreshControl
        refreshControl.addTarget(self, action: #selector(recargar), for: .valueChanged)

        NSLayoutConstraint.activate([
            tablaSolicitudes.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tablaSolicitudes.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tablaSolicitudes.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tablaSolicitudes.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            estadoVacioLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            estadoVacioLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            estadoVacioLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            estadoVacioLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)
        ])
    }

    @objc private func recargar() {
        cargarSolicitudes()
    }

    func cargarSolicitudes() {
        let esAdmin = CoreDataStack.shared.obtenerSesionActual()?.usuario.rol == .admin
        let parametros: [String: Any]? = esAdmin ? ["verComo": "cuidador"] : nil

        Task {
            do {
                let lista: [SolicitudServicio] = try await APIClient.shared.solicitar(
                    endpoint: "/requests",
                    parametros: parametros
                )
                await MainActor.run {
                    self.solicitudes = lista
                    self.estadoVacioLabel.isHidden = !lista.isEmpty
                    self.tablaSolicitudes.reloadData()
                    self.refreshControl.endRefreshing()
                }
            } catch {
                await MainActor.run {
                    self.refreshControl.endRefreshing()
                    self.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
                }
            }
        }
    }


    private func mostrarAlerta(titulo: String, mensaje: String) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
    }
}

extension SolicitudesCuidadorViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return solicitudes.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let celda = tableView.dequeueReusableCell(withIdentifier: SolicitudCuidadorCelda.identificador, for: indexPath) as? SolicitudCuidadorCelda else {
            return UITableViewCell()
        }
        celda.configurar(con: solicitudes[indexPath.row])
        return celda
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let solicitud = solicitudes[indexPath.row]
        let detalleVC = DetalleSolicitudCuidadorViewController(solicitud: solicitud)
        detalleVC.alActualizarSolicitud = { [weak self] in
            self?.cargarSolicitudes()
        }
        let nav = UINavigationController(rootViewController: detalleVC)
        present(nav, animated: true)
    }
}

private final class SolicitudCuidadorCelda: UITableViewCell {
    static let identificador = "SolicitudCuidadorCelda"

    private let tituloLabel = UILabel()
    private let estadoLabel = UILabel()
    private let subtituloLabel = UILabel()
    private let gananciaLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryType = .disclosureIndicator

        tituloLabel.font = .systemFont(ofSize: 16, weight: .bold)
        estadoLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        estadoLabel.textAlignment = .right

        subtituloLabel.font = .systemFont(ofSize: 13)
        subtituloLabel.textColor = .secondaryLabel
        subtituloLabel.numberOfLines = 2

        gananciaLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        gananciaLabel.textColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0) // #2E9E6B

        let filaTop = UIStackView(arrangedSubviews: [tituloLabel, estadoLabel])
        filaTop.axis = .horizontal

        let stack = UIStackView(arrangedSubviews: [filaTop, subtituloLabel, gananciaLabel])
        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configurar(con s: SolicitudServicio) {
        let servicioTitulo = TipoServicio(rawValue: s.tipoServicio)?.tituloMostrar ?? s.tipoServicio.capitalized
        tituloLabel.text = "🐶 \(s.nombreMascota ?? "Perro") • \(servicioTitulo)"

        estadoLabel.text = s.estado.tituloMostrar
        switch s.estado {
        case .pendiente: estadoLabel.textColor = .systemOrange
        case .aceptado, .enCurso: estadoLabel.textColor = .systemBlue
        case .completado: estadoLabel.textColor = .systemGreen
        case .rechazado, .cancelado: estadoLabel.textColor = .systemRed
        }

        let fecha = s.fechaProgramada ?? "Por definir"
        subtituloLabel.text = "Dueño: \(s.nombreDueno ?? "-")\n📅 \(fecha) (\(s.horas)h)"

        let ganancia = s.gananciaCuidador ?? (s.subtotal * 0.85)
        let estadoPago = s.estadoPago ?? (s.estaPagado ? .liberado : .reembolsado)
        gananciaLabel.text = String(format: "Tu ganancia: S/ %.2f (%@)", ganancia, estadoPago.tituloMostrar)
    }
}
