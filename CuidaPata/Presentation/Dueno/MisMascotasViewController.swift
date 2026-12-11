import UIKit

final class MisMascotasViewController: UIViewController {

    private var mascotas: [Mascota] = []

    private let botonAgregar: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "+ Agregar Mascota"
        config.baseBackgroundColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0) // #2E9E6B
        config.cornerStyle = .medium
        let btn = UIButton(configuration: config)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    private let tablaMascotas: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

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

    private func configurarInterfaz() {
        view.addSubview(botonAgregar)
        view.addSubview(tablaMascotas)
        view.addSubview(estadoVacioLabel)

        botonAgregar.addTarget(self, action: #selector(mostrarFormularioAgregarMascota), for: .touchUpInside)

        tablaMascotas.dataSource = self
        tablaMascotas.delegate = self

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

    private func cargarMascotas() {
        Task {
            do {
                let lista: [Mascota] = try await APIClient.shared.solicitar(endpoint: "/pets")
                await MainActor.run {
                    self.mascotas = lista
                    self.estadoVacioLabel.isHidden = !lista.isEmpty
                    self.tablaMascotas.reloadData()
                }
            } catch {
                await MainActor.run {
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


    private func eliminarMascota(id: Int, indexPath: IndexPath) {
        Task {
            do {
                let _: RespuestaEliminadoAPI = try await APIClient.shared.solicitar(
                    endpoint: "/pets/\(id)",
                    metodo: .delete
                )
                await MainActor.run {
                    self.mascotas.remove(at: indexPath.row)
                    self.tablaMascotas.deleteRows(at: [indexPath], with: .automatic)
                    self.estadoVacioLabel.isHidden = !self.mascotas.isEmpty
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "No se pudo eliminar", mensaje: error.localizedDescription)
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

// MARK: - UITableViewDataSource & Delegate (Editar y Eliminar)

extension MisMascotasViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return mascotas.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let celda = UITableViewCell(style: .subtitle, reuseIdentifier: "CeldaMascota")
        celda.accessoryType = .disclosureIndicator
        let m = mascotas[indexPath.row]
        celda.textLabel?.text = "🐶 \(m.nombre)"
        celda.textLabel?.font = .systemFont(ofSize: 16, weight: .semibold)

        let razaTxt = (m.raza?.isEmpty == false) ? m.raza! : "Mestizo"
        let edadTxt = "\(m.edad ?? 1) años"
        let tamanoTxt = TamanoMascota(rawValue: m.tamano ?? "")?.tituloMostrar ?? "Mediano"
        let notasTxt = (m.necesidadesEspeciales?.isEmpty == false && m.necesidadesEspeciales != "Ninguna")
            ? "\n⚠️ \(m.necesidadesEspeciales!)"
            : ""

        celda.detailTextLabel?.numberOfLines = 2
        celda.detailTextLabel?.text = "\(razaTxt) • \(edadTxt) • Tamaño: \(tamanoTxt)\(notasTxt)"
        celda.detailTextLabel?.textColor = .secondaryLabel
        return celda
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        abrirModalEditar(mascota: mascotas[indexPath.row])
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let mascota = mascotas[indexPath.row]

        let accionEliminar = UIContextualAction(style: .destructive, title: "Eliminar") { [weak self] _, _, completado in
            let alerta = UIAlertController(
                title: "¿Eliminar a \(mascota.nombre)?",
                message: "Esta acción eliminará su ficha permanentemente.",
                preferredStyle: .alert
            )
            alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel) { _ in completado(false) })
            alerta.addAction(UIAlertAction(title: "Eliminar", style: .destructive) { _ in
                self?.eliminarMascota(id: mascota.id, indexPath: indexPath)
                completado(true)
            })
            self?.present(alerta, animated: true)
        }

        let accionEditar = UIContextualAction(style: .normal, title: "Editar") { [weak self] _, _, completado in
            self?.abrirModalEditar(mascota: mascota)
            completado(true)
        }
        accionEditar.backgroundColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0) // #2E9E6B

        return UISwipeActionsConfiguration(actions: [accionEliminar, accionEditar])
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
}
