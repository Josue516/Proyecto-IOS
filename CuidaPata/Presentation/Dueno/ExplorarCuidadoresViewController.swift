import UIKit

final class ExplorarCuidadoresViewController: UIViewController {

    private var cuidadoresTodos: [CuidadorDetalle] = []
    private var cuidadoresFiltrados: [CuidadorDetalle] = []
    private var servicioSeleccionado: TipoServicio? = nil

    // MARK: - Elementos UI

    private let filtroDistritoTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "Filtrar por distrito (ej. Miraflores, Surco)..."
        tf.borderStyle = .roundedRect
        tf.clearButtonMode = .whileEditing
        tf.autocorrectionType = .no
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
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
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
        filtroDistritoTextField.addTarget(self, action: #selector(aplicarFiltrosLocales), for: .editingChanged)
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

        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    // MARK: - Carga y Filtrado de Datos

    @objc private func recargarDatos() {
        cargarCuidadores()
    }

    @objc private func cambioFiltroServicio() {
        let idx = filtroServicioSegment.selectedSegmentIndex
        servicioSeleccionado = (idx == 0) ? nil : TipoServicio.allCases[idx - 1]
        aplicarFiltrosLocales()
    }

    func cargarCuidadores() {
        Task {
            do {
                let lista: [CuidadorDetalle] = try await APIClient.shared.solicitar(endpoint: "/sitters")
                await MainActor.run {
                    self.cuidadoresTodos = lista
                    self.aplicarFiltrosLocales()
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

    private func normalizarTexto(_ texto: String) -> String {
        return texto
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_PE"))
    }

    @objc private func aplicarFiltrosLocales() {
        let busquedaNormalizada = normalizarTexto(filtroDistritoTextField.text ?? "")

        cuidadoresFiltrados = cuidadoresTodos.filter { cuidador in
            let coincideServicio: Bool
            if let servicio = servicioSeleccionado {
                coincideServicio = cuidador.serviciosOfrecidos.contains(servicio.rawValue)
            } else {
                coincideServicio = true
            }

            let coincideDistrito: Bool
            if busquedaNormalizada.isEmpty {
                coincideDistrito = true
            } else {
                let distritoCuidador = normalizarTexto(cuidador.distrito ?? "")
                coincideDistrito = distritoCuidador.contains(busquedaNormalizada)
            }

            return coincideServicio && coincideDistrito
        }

        estadoVacioLabel.isHidden = !cuidadoresFiltrados.isEmpty
        tablaCuidadores.reloadData()
    }
}

// MARK: - UITextFieldDelegate (Bloqueo de Números)

extension ExplorarCuidadoresViewController: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if string.isEmpty { return true }
        if string.rangeOfCharacter(from: .decimalDigits) != nil {
            return false
        }
        return true
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        aplicarFiltrosLocales()
        return true
    }

    func textFieldShouldClear(_ textField: UITextField) -> Bool {
        DispatchQueue.main.async { self.aplicarFiltrosLocales() }
        return true
    }
}

// MARK: - UITableViewDataSource & Delegate

extension ExplorarCuidadoresViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return cuidadoresFiltrados.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let celda = tableView.dequeueReusableCell(withIdentifier: CuidadorCelda.identificador, for: indexPath) as? CuidadorCelda else {
            return UITableViewCell()
        }
        celda.configurar(con: cuidadoresFiltrados[indexPath.row])
        return celda
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let cuidador = cuidadoresFiltrados[indexPath.row]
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
        l.textColor = .label
        return l
    }()

    private let tarifaLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 16, weight: .bold)
        l.textColor = .cuidaPataVerde
        l.textAlignment = .right
        l.setContentHuggingPriority(.required, for: .horizontal)
        l.setContentCompressionResistancePriority(.required, for: .horizontal)
        return l
    }()

    // Insignia destacada de calificación y reseñas
    private let insigniaResenasView: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.12)
        v.layer.cornerRadius = 8
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let iconoEstrellaView: UIImageView = {
        let config = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        let iv = UIImageView(image: UIImage(systemName: "star.fill", withConfiguration: config))
        iv.tintColor = .systemOrange
        iv.contentMode = .scaleAspectFit
        iv.setContentHuggingPriority(.required, for: .horizontal)
        return iv
    }()

    private let resenasLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 13, weight: .semibold)
        l.textColor = .label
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
        filaSuperior.alignment = .center
        filaSuperior.spacing = 8

        // Contenido interno de la insignia de reseñas
        let contenidoInsignia = UIStackView(arrangedSubviews: [iconoEstrellaView, resenasLabel])
        contenidoInsignia.axis = .horizontal
        contenidoInsignia.alignment = .center
        contenidoInsignia.spacing = 5
        contenidoInsignia.translatesAutoresizingMaskIntoConstraints = false

        insigniaResenasView.addSubview(contenidoInsignia)
        NSLayoutConstraint.activate([
            contenidoInsignia.topAnchor.constraint(equalTo: insigniaResenasView.topAnchor, constant: 4),
            contenidoInsignia.bottomAnchor.constraint(equalTo: insigniaResenasView.bottomAnchor, constant: -4),
            contenidoInsignia.leadingAnchor.constraint(equalTo: insigniaResenasView.leadingAnchor, constant: 8),
            contenidoInsignia.trailingAnchor.constraint(equalTo: insigniaResenasView.trailingAnchor, constant: -10)
        ])

        // Contenedor para que la insignia se ajuste al ancho de su texto
        let filaResenas = UIStackView(arrangedSubviews: [insigniaResenasView, UIView()])
        filaResenas.axis = .horizontal

        let stack = UIStackView(arrangedSubviews: [filaSuperior, filaResenas, detallesLabel, serviciosLabel, bioLabel])
        stack.axis = .vertical
        stack.spacing = 6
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
        // Formato limpio de estrellas y pluralización de reseñas
        let calificacion = cuidador.calificacionPromedio ?? 5.0
        let resenas = cuidador.totalResenas ?? 0
        let esEntero = calificacion.truncatingRemainder(dividingBy: 1) == 0
        let puntajeTexto = String(format: esEntero ? "%.0f" : "%.1f", calificacion)
        let palabraEstrella = (puntajeTexto == "1") ? "estrella" : "estrellas"
        let palabraResena = (resenas == 1) ? "reseña" : "reseñas"

        resenasLabel.text = "\(puntajeTexto) \(palabraEstrella) (\(resenas) \(palabraResena))"

        let distrito = cuidador.distrito ?? "Lima"
        let palabraAnos = (cuidador.anosExperiencia == 1) ? "año" : "años"
        detallesLabel.text = "\(distrito) • \(cuidador.anosExperiencia) \(palabraAnos) de experiencia"

        let serviciosTexto = cuidador.serviciosOfrecidos
            .map { $0.replacingOccurrences(of: "_", with: " ").capitalized }
            .joined(separator: " · ")
        serviciosLabel.text = "Servicios: \(serviciosTexto.isEmpty ? "General" : serviciosTexto)"
        bioLabel.text = (cuidador.biografia?.isEmpty == false) ? cuidador.biografia : "Sin descripción adicional."
    }
}

