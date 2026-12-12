import UIKit

final class AgregarMascotaViewController: UIViewController {

    var mascotaAEditar: Mascota?
    var alGuardarExitosamente: (() -> Void)?

    private let razasPerro = [
        "Mestizo", "Labrador Retriever", "Golden Retriever", "Pastor Alemán",
        "Bulldog Francés", "Poodle / Caniche", "Shih Tzu", "Schnauzer",
        "Chihuahua", "Pug", "Beagle", "Husky Siberiano",
        "Cocker Spaniel", "Rottweiler", "Otra raza"
    ]
    private var razaSeleccionada: String = "Mestizo"

    // MARK: - Elementos UI

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    private let nombreTextField = AgregarMascotaViewController.crearCampo(placeholder: "Nombre de tu perro * (ej. Rocky)")

    private lazy var selectorRazaButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.title = "Raza: Mestizo ▾"
        config.baseForegroundColor = .label
        config.baseBackgroundColor = .secondarySystemBackground
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)

        let btn = UIButton(configuration: config)
        btn.contentHorizontalAlignment = .leading
        btn.showsMenuAsPrimaryAction = true
        btn.heightAnchor.constraint(equalToConstant: 46).isActive = true
        return btn
    }()

    private let otraRazaTextField: UITextField = {
        let tf = AgregarMascotaViewController.crearCampo(placeholder: "Especifica la raza *")
        tf.isHidden = true
        return tf
    }()

    private let edadTextField: UITextField = {
        let tf = AgregarMascotaViewController.crearCampo(placeholder: "Edad en años * (0 - 25)", teclado: .numberPad)
        tf.tag = 101
        return tf
    }()

    private let selectorTamanoSegment: UISegmentedControl = {
        let sc = UISegmentedControl(items: TamanoMascota.allCases.map { $0.tituloMostrar })
        sc.selectedSegmentIndex = 1 // Mediano por defecto
        return sc
    }()

    private let guiaTamanoLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 12, weight: .medium)
        l.textColor = .secondaryLabel
        l.numberOfLines = 0
        return l
    }()

    private let necesidadesTextField = AgregarMascotaViewController.crearCampo(placeholder: "Necesidades especiales (alergias, medicación, carácter)")

    private let botonGuardar: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Guardar Mascota"
        config.baseBackgroundColor = .cuidaPataVerde // #2E9E6B
        config.cornerStyle = .medium
        config.buttonSize = .large
        return UIButton(configuration: config)
    }()

    // MARK: - Ciclo de Vida

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Cancelar", style: .plain, target: self, action: #selector(cerrar))

        configurarInterfaz()
        configurarModoEdicionSiAplica()
        configurarMenuRazas()
        actualizarGuiaTamano()
    }

    private func configurarMenuRazas() {
        let acciones = razasPerro.map { raza in
            UIAction(title: raza, state: (raza == razaSeleccionada) ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.razaSeleccionada = raza
                self.selectorRazaButton.configuration?.title = "Raza: \(raza) ▾"
                self.otraRazaTextField.isHidden = (raza != "Otra raza")
                if raza != "Otra raza" {
                    self.otraRazaTextField.text = ""
                }
                self.configurarMenuRazas()
            }
        }
        selectorRazaButton.menu = UIMenu(title: "Selecciona la raza", children: acciones)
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

        edadTextField.delegate = self
        selectorTamanoSegment.addTarget(self, action: #selector(actualizarGuiaTamano), for: .valueChanged)

        [
            crearEtiqueta("Datos de la Mascota (*)"),
            nombreTextField,
            selectorRazaButton,
            otraRazaTextField,
            edadTextField,
            crearEtiqueta("Tamaño y Rango de Peso (*)"),
            selectorTamanoSegment,
            guiaTamanoLabel,
            crearEtiqueta("Cuidados Especiales"),
            necesidadesTextField,
            botonGuardar
        ].forEach { stackView.addArrangedSubview($0) }

        botonGuardar.addTarget(self, action: #selector(validarYGuardar), for: .touchUpInside)

        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        view.addGestureRecognizer(tap)
    }

    private func configurarModoEdicionSiAplica() {
        guard let mascota = mascotaAEditar else {
            title = "Registrar Mascota"
            botonGuardar.configuration?.title = "Guardar Mascota"
            return
        }

        title = "Editar Mascota"
        botonGuardar.configuration?.title = "Guardar Cambios"

        nombreTextField.text = mascota.nombre

        let razaActual = (mascota.raza?.isEmpty == false) ? mascota.raza! : "Mestizo"
        if razasPerro.contains(razaActual) && razaActual != "Otra raza" {
            razaSeleccionada = razaActual
            selectorRazaButton.configuration?.title = "Raza: \(razaActual) ▾"
            otraRazaTextField.isHidden = true
        } else {
            razaSeleccionada = "Otra raza"
            selectorRazaButton.configuration?.title = "Raza: Otra raza ▾"
            otraRazaTextField.isHidden = false
            otraRazaTextField.text = razaActual
        }

        edadTextField.text = "\(mascota.edad ?? 1)"

        if let tamano = TamanoMascota(rawValue: mascota.tamano ?? "mediano"),
           let idx = TamanoMascota.allCases.firstIndex(of: tamano) {
            selectorTamanoSegment.selectedSegmentIndex = idx
        }

        let notas = mascota.necesidadesEspeciales ?? ""
        necesidadesTextField.text = (notas == "Ninguna") ? "" : notas
    }

    @objc private func actualizarGuiaTamano() {
        let seleccion = TamanoMascota.allCases[selectorTamanoSegment.selectedSegmentIndex]
        let detalleSeleccion: String
        switch seleccion {
        case .pequeno:
            detalleSeleccion = "Seleccionado: Pequeño (1 a 10 kg) - ideal para Chihuahua, Shih Tzu, Pug o Poodle Toy."
        case .mediano:
            detalleSeleccion = "Seleccionado: Mediano (11 a 25 kg) - ideal para Beagle, Cocker Spaniel, Bulldog Francés o mestizos medianos."
        case .grande:
            detalleSeleccion = "Seleccionado: Grande (Más de 25 kg) - ideal para Labrador, Golden Retriever, Pastor Alemán o Husky."
        }

        guiaTamanoLabel.text = """
        Referencia: Pequeño (1-10 kg) • Mediano (11-25 kg) • Grande (+25 kg)
        \(detalleSeleccion)
        """
    }

    private func crearEtiqueta(_ texto: String) -> UILabel {
        let l = UILabel()
        l.text = texto
        l.font = .systemFont(ofSize: 13, weight: .bold)
        l.textColor = .secondaryLabel
        return l
    }

    private static func crearCampo(placeholder: String, teclado: UIKeyboardType = .default) -> UITextField {
        let tf = UITextField()
        tf.placeholder = placeholder
        tf.borderStyle = .roundedRect
        tf.keyboardType = teclado
        tf.autocorrectionType = .no
        tf.heightAnchor.constraint(equalToConstant: 46).isActive = true
        return tf
    }

    // MARK: - Validación y Guardado (POST o PUT)

    @objc private func validarYGuardar() {
        let nombre = nombreTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !nombre.isEmpty else {
            mostrarAlerta(titulo: "Nombre requerido", mensaje: "Ingresa el nombre de tu perro.")
            return
        }

        let razaFinal: String
        if razaSeleccionada == "Otra raza" {
            let personalizada = otraRazaTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !personalizada.isEmpty else {
                mostrarAlerta(titulo: "Raza requerida", mensaje: "Escribe el nombre de la raza.")
                return
            }
            razaFinal = personalizada
        } else {
            razaFinal = razaSeleccionada
        }

        guard let edadTexto = edadTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              let edad = Int(edadTexto), edad >= 0 && edad <= 25 else {
            mostrarAlerta(titulo: "Edad inválida", mensaje: "Ingresa una edad válida para un perro (entre 0 y 25 años).")
            return
        }

        let tamanoSeleccionado = TamanoMascota.allCases[selectorTamanoSegment.selectedSegmentIndex]
        let necesidades = necesidadesTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        botonGuardar.isEnabled = false

        // Modo Edición (PUT /api/pets/:id)
        if let mascotaExistente = mascotaAEditar {
            let payloadEdicion = SolicitudActualizarMascota(
                nombre: nombre,
                raza: razaFinal,
                edad: edad,
                tamano: tamanoSeleccionado.rawValue,
                necesidadesEspeciales: necesidades
            )

            Task {
                do {
                    let _: Mascota = try await APIClient.shared.solicitarConCuerpoEncodable(
                        endpoint: "/pets/\(mascotaExistente.id)",
                        metodo: .put,
                        cuerpo: payloadEdicion
                    )
                    await MainActor.run {
                        self.alGuardarExitosamente?()
                        self.dismiss(animated: true)
                    }
                } catch {
                    await MainActor.run {
                        self.botonGuardar.isEnabled = true
                        self.mostrarAlerta(titulo: "Error al actualizar", mensaje: error.localizedDescription)
                    }
                }
            }
            return
        }

        // Modo Registro Nuevo (POST /api/pets)
        let payloadNuevo = SolicitudCrearMascota(
            nombre: nombre,
            especie: "Perro",
            raza: razaFinal,
            edad: edad,
            tamano: tamanoSeleccionado.rawValue,
            necesidadesEspeciales: necesidades
        )

        Task {
            do {
                let _: Mascota = try await APIClient.shared.solicitarConCuerpoEncodable(
                    endpoint: "/pets",
                    metodo: .post,
                    cuerpo: payloadNuevo
                )
                await MainActor.run {
                    self.alGuardarExitosamente?()
                    self.dismiss(animated: true)
                }
            } catch {
                await MainActor.run {
                    self.botonGuardar.isEnabled = true
                    self.mostrarAlerta(titulo: "Error al guardar", mensaje: error.localizedDescription)
                }
            }
        }
    }

    @objc private func cerrar() {
        dismiss(animated: true)
    }
}

extension AgregarMascotaViewController: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if string.isEmpty { return true }
        let textoActual = textField.text ?? ""
        guard let rangoTexto = Range(range, in: textoActual) else { return false }
        let textoResultante = textoActual.replacingCharacters(in: rangoTexto, with: string)

        if textField.tag == 101 {
            let soloDigitos = CharacterSet.decimalDigits.isSuperset(of: CharacterSet(charactersIn: string))
            return soloDigitos && textoResultante.count <= 2
        }
        return true
    }
}
