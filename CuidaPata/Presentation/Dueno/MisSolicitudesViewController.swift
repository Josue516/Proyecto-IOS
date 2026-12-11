import UIKit

final class MisSolicitudesViewController: UIViewController {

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
        l.text = "Aún no has solicitado ningún servicio.\nExplora cuidadores en la pestaña 'Buscar'."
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
        tablaSolicitudes.register(SolicitudDuenoCelda.self, forCellReuseIdentifier: SolicitudDuenoCelda.identificador)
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
        Task {
            do {
                let lista: [SolicitudServicio] = try await APIClient.shared.solicitar(endpoint: "/requests")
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

extension MisSolicitudesViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return solicitudes.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let celda = tableView.dequeueReusableCell(withIdentifier: SolicitudDuenoCelda.identificador, for: indexPath) as? SolicitudDuenoCelda else {
            return UITableViewCell()
        }
        celda.configurar(con: solicitudes[indexPath.row])
        return celda
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let solicitud = solicitudes[indexPath.row]
        let detalleVC = DetalleSolicitudDuenoViewController(solicitud: solicitud)
        detalleVC.alActualizarSolicitud = { [weak self] in
            self?.cargarSolicitudes()
        }
        let nav = UINavigationController(rootViewController: detalleVC)
        present(nav, animated: true)
    }
}

private final class SolicitudDuenoCelda: UITableViewCell {
    static let identificador = "SolicitudDuenoCelda"

    private let tituloLabel = UILabel()
    private let estadoLabel = UILabel()
    private let subtituloLabel = UILabel()
    private let actualizacionLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryType = .disclosureIndicator

        tituloLabel.font = .systemFont(ofSize: 16, weight: .bold)
        estadoLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        estadoLabel.textAlignment = .right

        subtituloLabel.font = .systemFont(ofSize: 13)
        subtituloLabel.textColor = .secondaryLabel
        subtituloLabel.numberOfLines = 2

        actualizacionLabel.font = .italicSystemFont(ofSize: 12)
        actualizacionLabel.textColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0)
        actualizacionLabel.numberOfLines = 2

        let filaTop = UIStackView(arrangedSubviews: [tituloLabel, estadoLabel])
        filaTop.axis = .horizontal

        let stack = UIStackView(arrangedSubviews: [filaTop, subtituloLabel, actualizacionLabel])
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

        let estadoPagoActual = s.estadoPago ?? (s.estaPagado ? .liberado : .reembolsado)
        let badgePago: String
        switch estadoPagoActual {
        case .retenido:
            badgePago = "🔒 Retenido"
            estadoLabel.textColor = .systemOrange
        case .liberado:
            badgePago = "✅ Liberado"
            estadoLabel.textColor = .systemGreen
        case .reembolsado:
            badgePago = "↩️ Reembolsado"
            estadoLabel.textColor = .systemBlue
        }

        estadoLabel.text = "\(s.estado.tituloMostrar) • \(badgePago)"

        let fecha = s.fechaProgramada ?? "Por definir"
        subtituloLabel.text = "Cuidador: \(s.nombreCuidador ?? "-")\n📅 \(fecha) (\(s.horas)h) • S/ \(String(format: "%.2f", s.subtotal))"

        if let act = s.ultimaActualizacionTexto, !act.isEmpty {
            actualizacionLabel.isHidden = false
            actualizacionLabel.text = "💬 Último reporte: \"\(act)\""
        } else {
            actualizacionLabel.isHidden = true
        }
    }

}
