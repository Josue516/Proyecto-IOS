import UIKit

final class MisMascotasViewController: UIViewController {

    private var mascotasActivas: [Mascota] = []
    private var mascotasInactivas: [Mascota] = []

    private let botonAgregar: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "+ Agregar Mascota"
        config.baseBackgroundColor = .cuidaPataVerde // #2E9E6B
        config.cornerStyle = .medium
        let btn = UIButton(configuration: config)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    private let tablaMascotas: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.rowHeight = UITableView.automaticDimension
        tv.estimatedRowHeight = 76
        return tv
    }()

    private let refreshControl = UIRefreshControl()

    private let estadoVacioLabel: UILabel = {
        let l = UILabel()
        l.text = "Aún no tienes mascotas registradas.\nToca '+ Agregar Mascota' para registrar una."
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
        configurarInterfaz()
        cargarMascotas()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarMascotas()
    }

    private func configurarInterfaz() {
        view.addSubview(botonAgregar)
        view.addSubview(tablaMascotas)
        view.addSubview(estadoVacioLabel)

        botonAgregar.addTarget(self, action: #selector(mostrarFormularioAgregarMascota), for: .touchUpInside)

        tablaMascotas.dataSource = self
        tablaMascotas.delegate = self
        tablaMascotas.register(CeldaMascota.self, forCellReuseIdentifier: CeldaMascota.identificador)
        tablaMascotas.refreshControl = refreshControl
        refreshControl.addTarget(self, action: #selector(recargar), for: .valueChanged)

        NSLayoutConstraint.activate([
            botonAgregar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            botonAgregar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            botonAgregar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            botonAgregar.heightAnchor.constraint(equalToConstant: 44),

            tablaMascotas.topAnchor.constraint(equalTo: botonAgregar.bottomAnchor, constant: 8),
            tablaMascotas.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tablaMascotas.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tablaMascotas.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            estadoVacioLabel.centerXAnchor.constraint(equalTo: tablaMascotas.centerXAnchor),
            estadoVacioLabel.centerYAnchor.constraint(equalTo: tablaMascotas.centerYAnchor),
            estadoVacioLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            estadoVacioLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)
        ])
    }

    @objc private func recargar() {
        cargarMascotas()
    }

    private func cargarMascotas() {
        Task {
            do {
                let lista: [Mascota] = try await APIClient.shared.solicitar(
                    endpoint: "/pets",
                    parametros: ["incluirInactivas": "true"]
                )
                await MainActor.run {
                    self.mascotasActivas = lista.filter { $0.estaActivo ?? true }
                    self.mascotasInactivas = lista.filter { !($0.estaActivo ?? true) }
                    self.estadoVacioLabel.isHidden = !lista.isEmpty
                    self.tablaMascotas.reloadData()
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

    @objc private func mostrarFormularioAgregarMascota() {
        let modalVC = AgregarMascotaViewController()
        modalVC.alGuardarExitosamente = { [weak self] in
            self?.cargarMascotas()
        }
        let nav = UINavigationController(rootViewController: modalVC)
        present(nav, animated: true)
    }

    private func abrirModalEditar(mascota: Mascota) {
        let modalVC = AgregarMascotaViewController()
        modalVC.mascotaAEditar = mascota
        modalVC.alGuardarExitosamente = { [weak self] in
            self?.cargarMascotas()
        }
        let nav = UINavigationController(rootViewController: modalVC)
        present(nav, animated: true)
    }

    // MARK: - Confirmaciones y Llamadas API

    private func confirmarMoverAPapelera(_ mascota: Mascota) {
        let alerta = UIAlertController(
            title: "¿Mover a \(mascota.nombre) a la papelera?",
            message: "Dejará de estar disponible para nuevos servicios, pero podrás restaurarla después.",
            preferredStyle: .alert
        )
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Mover a Papelera", style: .destructive) { [weak self] _ in
            self?.enviarAPapelera(id: mascota.id)
        })
        present(alerta, animated: true)
    }

    private func enviarAPapelera(id: Int) {
        Task {
            do {
                let _: RespuestaEstadoMascota = try await APIClient.shared.solicitar(
                    endpoint: "/pets/\(id)",
                    metodo: .delete
                )
                await MainActor.run {
                    self.cargarMascotas()
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "No se pudo mover a papelera", mensaje: error.localizedDescription)
                }
            }
        }
    }

    private func restaurarMascota(id: Int, nombre: String) {
        Task {
            do {
                let _: RespuestaEstadoMascota = try await APIClient.shared.solicitar(
                    endpoint: "/pets/\(id)/restore",
                    metodo: .patch
                )
                await MainActor.run {
                    self.cargarMascotas()
                    self.mostrarAlerta(titulo: "Mascota Restaurada", mensaje: "\(nombre) vuelve a estar activa.")
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "No se pudo restaurar", mensaje: error.localizedDescription)
                }
            }
        }
    }

    private func confirmarEliminacionDefinitiva(_ mascota: Mascota) {
        let alerta = UIAlertController(
            title: "¿Eliminar definitivamente a \(mascota.nombre)?",
            message: "Esta acción eliminará su ficha permanentemente y no se puede deshacer.",
            preferredStyle: .alert
        )
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Eliminar", style: .destructive) { [weak self] _ in
            self?.eliminarMascotaDefinitivamente(id: mascota.id)
        })
        present(alerta, animated: true)
    }

    private func eliminarMascotaDefinitivamente(id: Int) {
        Task {
            do {
                let _: RespuestaEstadoMascota = try await APIClient.shared.solicitar(
                    endpoint: "/pets/\(id)/permanent",
                    metodo: .delete
                )
                await MainActor.run {
                    self.cargarMascotas()
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "No se pudo eliminar", mensaje: error.localizedDescription)
                }
            }
        }
    }

    private func mostrarOpcionesPapelera(para mascota: Mascota) {
        let hoja = UIAlertController(
            title: "\(mascota.nombre) está en la papelera",
            message: "Selecciona una acción para esta mascota:",
            preferredStyle: .actionSheet
        )
        hoja.addAction(UIAlertAction(title: "Restaurar Mascota", style: .default) { [weak self] _ in
            self?.restaurarMascota(id: mascota.id, nombre: mascota.nombre)
        })
        hoja.addAction(UIAlertAction(title: "Eliminar Definitivamente", style: .destructive) { [weak self] _ in
            self?.confirmarEliminacionDefinitiva(mascota)
        })
        hoja.addAction(UIAlertAction(title: "Cancelar", style: .cancel))

        if let popover = hoja.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        present(hoja, animated: true)
    }
}

// MARK: - UITableViewDataSource & Delegate

extension MisMascotasViewController: UITableViewDataSource, UITableViewDelegate {

    func numberOfSections(in tableView: UITableView) -> Int {
        return mascotasInactivas.isEmpty ? 1 : 2
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        if section == 0 {
            return mascotasActivas.isEmpty ? nil : "Mis Mascotas Activas"
        }
        return "Papelera (Inactivas)"
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return section == 0 ? mascotasActivas.count : mascotasInactivas.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let celda = tableView.dequeueReusableCell(withIdentifier: CeldaMascota.identificador, for: indexPath) as? CeldaMascota else {
            return UITableViewCell()
        }

        let esActiva = (indexPath.section == 0)
        let mascota = esActiva ? mascotasActivas[indexPath.row] : mascotasInactivas[indexPath.row]

        let menu: UIMenu
        if esActiva {
            let accionEditar = UIAction(title: "Editar", image: UIImage(systemName: "pencil")) { [weak self] _ in
                self?.abrirModalEditar(mascota: mascota)
            }
            let accionPapelera = UIAction(title: "Mover a Papelera", image: UIImage(systemName: "archivebox"), attributes: .destructive) { [weak self] _ in
                self?.confirmarMoverAPapelera(mascota)
            }
            menu = UIMenu(title: mascota.nombre, children: [accionEditar, accionPapelera])
        } else {
            let accionRestaurar = UIAction(title: "Restaurar Mascota", image: UIImage(systemName: "arrow.uturn.backward")) { [weak self] _ in
                self?.restaurarMascota(id: mascota.id, nombre: mascota.nombre)
            }
            let accionEliminar = UIAction(title: "Eliminar Definitivamente", image: UIImage(systemName: "trash"), attributes: .destructive) { [weak self] _ in
                self?.confirmarEliminacionDefinitiva(mascota)
            }
            menu = UIMenu(title: "\(mascota.nombre) (Inactiva)", children: [accionRestaurar, accionEliminar])
        }

        celda.configurar(con: mascota, esActiva: esActiva, menuOpciones: menu)
        return celda
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 0 {
            abrirModalEditar(mascota: mascotasActivas[indexPath.row])
        } else {
            mostrarOpcionesPapelera(para: mascotasInactivas[indexPath.row])
        }
    }
}

// MARK: - Celda Personalizada con Botón de Opciones

private final class CeldaMascota: UITableViewCell {
    static let identificador = "CeldaMascota"

    private let nombreLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 16, weight: .semibold)
        return l
    }()

    private let detalleLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 13)
        l.numberOfLines = 2
        return l
    }()

    private let botonOpciones: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.image = UIImage(systemName: "ellipsis.circle")
        config.baseForegroundColor = .cuidaPataVerde
        config.baseBackgroundColor = .cuidaPataVerde
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 10, bottom: 6, trailing: 10)

        let btn = UIButton(configuration: config)
        btn.showsMenuAsPrimaryAction = true
        btn.setContentHuggingPriority(.required, for: .horizontal)
        btn.setContentCompressionResistancePriority(.required, for: .horizontal)
        return btn
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        let stackTextos = UIStackView(arrangedSubviews: [nombreLabel, detalleLabel])
        stackTextos.axis = .vertical
        stackTextos.spacing = 4

        let filaPrincipal = UIStackView(arrangedSubviews: [stackTextos, botonOpciones])
        filaPrincipal.axis = .horizontal
        filaPrincipal.alignment = .center
        filaPrincipal.spacing = 12
        filaPrincipal.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(filaPrincipal)
        NSLayoutConstraint.activate([
            filaPrincipal.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            filaPrincipal.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            filaPrincipal.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),
            filaPrincipal.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configurar(con m: Mascota, esActiva: Bool, menuOpciones: UIMenu) {
        let razaTxt = (m.raza?.isEmpty == false) ? m.raza! : "Mestizo"
        let edadTxt = "\(m.edad ?? 1) años"
        let tamanoTxt = TamanoMascota(rawValue: m.tamano ?? "")?.tituloMostrar ?? "Mediano"

        if esActiva {
            nombreLabel.text = m.nombre
            nombreLabel.textColor = .label
            let notasTxt = (m.necesidadesEspeciales?.isEmpty == false && m.necesidadesEspeciales != "Ninguna")
                ? "\n! \(m.necesidadesEspeciales!)"
                : ""
            detalleLabel.text = "\(razaTxt) • \(edadTxt) • Tamaño: \(tamanoTxt)\(notasTxt)"
            detalleLabel.textColor = .secondaryLabel
        } else {
            nombreLabel.text = "\(m.nombre) (Inactiva)"
            nombreLabel.textColor = .secondaryLabel
            detalleLabel.text = "\(razaTxt) • \(edadTxt) • Toca el botón para restaurar o eliminar"
            detalleLabel.textColor = .tertiaryLabel
        }

        botonOpciones.menu = menuOpciones
    }
}
