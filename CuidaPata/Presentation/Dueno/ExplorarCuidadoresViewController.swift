import UIKit

final class ExplorarCuidadoresViewController: UIViewController {

    private var cuidadores: [CuidadorDetalle] = []
    private var servicioSeleccionado: TipoServicio? = nil

    // MARK: - Elementos UI

    private let filtroDistritoTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "Filtrar por distrito (ej. Miraflores, Surco)..."
        tf.borderStyle = .roundedRect
        tf.clearButtonMode = .whileEditing
        tf.returnKeyType = .search
        tf.translatesAutoresizingMaskIntoConstraints = false
        return tf
    }()

    private let filtroServicioSegment: UISegmentedControl = {
        let items = ["Todos"] + TipoServicio.allCases.map { $0.tituloMostrar }
        let sc = UISegmentedControl(items: items)
        sc.selectedSegmentIndex = 0
        sc.translatesAutoresizingMaskIntoConstraints = false
        return sc
    }()

    private let tablaCuidadores: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.rowHeight = UITableView.automaticDimension
        tv.estimatedRowHeight = 130
        return tv
    }()

    private let refreshControl = UIRefreshControl()

    private let estadoVacioLabel: UILabel = {
        let label = UILabel()
        label.text = "No se encontraron cuidadores con esos filtros."
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        label.isHidden = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    // MARK: - Ciclo de Vida

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Explorar Cuidadores"
        view.backgroundColor = .systemGroupedBackground
        configurarInterfaz()
        cargarCuidadores()
    }

    private func configurarInterfaz() {
        view.addSubview(filtroDistritoTextField)
        view.addSubview(filtroServicioSegment)
        view.addSubview(tablaCuidadores)
        view.addSubview(estadoVacioLabel)

        tablaCuidadores.dataSource = self
        tablaCuidadores.delegate = self
        tablaCuidadores.register(CuidadorCelda.self, forCellReuseIdentifier: CuidadorCelda.identificador)
        tablaCuidadores.refreshControl = refreshControl

        refreshControl.addTarget(self, action: #selector(recargarDatos), for: .valueChanged)
        filtroServicioSegment.addTarget(self, action: #selector(cambioFiltroServicio), for: .valueChanged)
        filtroDistritoTextField.delegate = self

        NSLayoutConstraint.activate([
            filtroDistritoTextField.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            filtroDistritoTextField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            filtroDistritoTextField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            filtroDistritoTextField.heightAnchor.constraint(equalToConstant: 40),

            filtroServicioSegment.topAnchor.constraint(equalTo: filtroDistritoTextField.bottomAnchor, constant: 10),
            filtroServicioSegment.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            filtroServicioSegment.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tablaCuidadores.topAnchor.constraint(equalTo: filtroServicioSegment.bottomAnchor, constant: 8),
            tablaCuidadores.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tablaCuidadores.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tablaCuidadores.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            estadoVacioLabel.centerXAnchor.constraint(equalTo: tablaCuidadores.centerXAnchor),
            estadoVacioLabel.centerYAnchor.constraint(equalTo: tablaCuidadores.centerYAnchor),
            estadoVacioLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            estadoVacioLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)
        ])
    }

    // MARK: - Carga de Datos

    @objc private func recargarDatos() {
        cargarCuidadores()
    }

    @objc private func cambioFiltroServicio() {
        let idx = filtroServicioSegment.selectedSegmentIndex
        servicioSeleccionado = (idx == 0) ? nil : TipoServicio.allCases[idx - 1]
        cargarCuidadores()
    }

    func cargarCuidadores() {
        var queryItems: [String] = []
        if let distrito = filtroDistritoTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !distrito.isEmpty,
           let distritoCodificado = distrito.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            queryItems.append("distrito=\(distritoCodificado)")
        }
        if let servicio = servicioSeleccionado {
            queryItems.append("servicio=\(servicio.rawValue)")
        }

        let endpoint = queryItems.isEmpty ? "/sitters" : "/sitters?\(queryItems.joined(separator: "&"))"

        Task {
            do {
                let lista: [CuidadorDetalle] = try await APIClient.shared.solicitar(endpoint: endpoint)
                await MainActor.run {
                    self.cuidadores = lista
                    self.estadoVacioLabel.isHidden = !lista.isEmpty
                    self.tablaCuidadores.reloadData()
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

// MARK: - UITextFieldDelegate

extension ExplorarCuidadoresViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        cargarCuidadores()
        return true
    }

    func textFieldShouldClear(_ textField: UITextField) -> Bool {
        DispatchQueue.main.async { self.cargarCuidadores() }
        return true
    }
}

// MARK: - UITableViewDataSource & Delegate

extension ExplorarCuidadoresViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return cuidadores.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let celda = tableView.dequeueReusableCell(withIdentifier: CuidadorCelda.identificador, for: indexPath) as? CuidadorCelda else {
            return UITableViewCell()
        }
        celda.configurar(con: cuidadores[indexPath.row])
        return celda
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let cuidador = cuidadores[indexPath.row]
        let modalVC = SolicitarServicioViewController(cuidador: cuidador)
        let nav = UINavigationController(rootViewController: modalVC)
        present(nav, animated: true)
    }
}

// MARK: - Celda Personalizada de Cuidador

private final class CuidadorCelda: UITableViewCell {
    static let identificador = "CuidadorCelda"

    private let nombreLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 17, weight: .bold)
        return l
    }()

    private let tarifaLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 16, weight: .semibold)
        l.textColor = .systemTeal
        l.textAlignment = .right
        return l
    }()

    private let detallesLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 13, weight: .medium)
        l.textColor = .secondaryLabel
        return l
    }()

    private let serviciosLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 13)
        l.textColor = .label
        l.numberOfLines = 2
        return l
    }()

    private let bioLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 13)
        l.textColor = .secondaryLabel
        l.numberOfLines = 2
        return l
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryType = .disclosureIndicator

        let filaSuperior = UIStackView(arrangedSubviews: [nombreLabel, tarifaLabel])
        filaSuperior.axis = .horizontal
        filaSuperior.distribution = .fillProportionally

        let stack = UIStackView(arrangedSubviews: [filaSuperior, detallesLabel, serviciosLabel, bioLabel])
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

    func configurar(con cuidador: CuidadorDetalle) {
        let miId = CoreDataStack.shared.obtenerSesionActual()?.usuario.id
        let esMiCuenta = (miId != nil && cuidador.usuarioId == miId)
        let sufijo = esMiCuenta ? " (Tu cuenta)" : ""

        nombreLabel.text = "\(cuidador.nombreCompleto ?? "Cuidador")\(sufijo)"
        tarifaLabel.text = String(format: "S/ %.2f/h", cuidador.tarifaHora)

        let distrito = cuidador.distrito ?? "Lima"
        let calificacion = cuidador.calificacionPromedio ?? 5.0
        let resenas = cuidador.totalResenas ?? 0
        detallesLabel.text = "📍 \(distrito) • ⭐️ \(String(format: "%.1f", calificacion)) (\(resenas)) • \(cuidador.anosExperiencia) años exp."

        let serviciosTexto = cuidador.serviciosOfrecidos
            .map { $0.replacingOccurrences(of: "_", with: " ").capitalized }
            .joined(separator: " · ")
        serviciosLabel.text = "Servicios: \(serviciosTexto.isEmpty ? "General" : serviciosTexto)"
        bioLabel.text = (cuidador.biografia?.isEmpty == false) ? cuidador.biografia : "Sin descripción adicional."
    }

}
