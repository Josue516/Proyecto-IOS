import UIKit

final class MisServiciosCuidadorViewController: UIViewController {

    private let distritosLima = [
        "Miraflores", "San Isidro", "Santiago de Surco", "San Borja",
        "La Molina", "Barranco", "Magdalena del Mar", "Jesús María",
        "Lince", "Pueblo Libre", "San Miguel", "Los Olivos",
        "San Martín de Porres", "Chorrillos", "Otro distrito"
    ]
    private var distritoSeleccionado: String = "Miraflores"

    // MARK: - Elementos UI

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    private lazy var selectorDistritoButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.title = "📍 Zona de cobertura: Miraflores ▾"
        config.baseForegroundColor = .label
        config.baseBackgroundColor = .systemBackground
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)

        let btn = UIButton(configuration: config)
        btn.contentHorizontalAlignment = .leading
        btn.showsMenuAsPrimaryAction = true
        btn.heightAnchor.constraint(equalToConstant: 46).isActive = true
        return btn
    }()

    private let otroDistritoTextField: UITextField = {
        let tf = MisServiciosCuidadorViewController.crearCampo(placeholder: "Escribe tu distrito de atención")
        tf.isHidden = true
        return tf
    }()

    private let tarifaTextField: UITextField = {
        let tf = MisServiciosCuidadorViewController.crearCampo(placeholder: "Tarifa por hora en S/ (ej. 25.00)", teclado: .decimalPad)
        tf.tag = 201
        return tf
    }()

    private let gananciaNetaLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 12, weight: .medium)
        l.textColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0) // #2E9E6B
        l.text = "Recibirás S/ 0.00 por hora (después del 15 % de comisión de plataforma)."
        l.numberOfLines = 0
        return l
    }()

    private let experienciaTextField: UITextField = {
        let tf = MisServiciosCuidadorViewController.crearCampo(placeholder: "Años de experiencia con perros (ej. 3)", teclado: .numberPad)
        tf.tag = 202
        return tf
    }()

    private let biografiaTextField = MisServiciosCuidadorViewController.crearCampo(placeholder: "Descripción de tu experiencia y cuidados")

    private let switchPaseo = UISwitch()
    private let switchDomicilio = UISwitch()
    private let switchGuarderia = UISwitch()

    private let botonGuardar: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Guardar Servicios y Tarifas"
        config.baseBackgroundColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0) // #2E9E6B
        config.cornerStyle = .medium
        config.buttonSize = .large
        return UIButton(configuration: config)
    }()

    // MARK: - Ciclo de Vida

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        configurarMenuDistritos()
        configurarInterfaz()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarConfiguracionActual()
    }

    private func configurarMenuDistritos() {
        let acciones = distritosLima.map { distrito in
            UIAction(title: distrito, state: (distrito == distritoSeleccionado) ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.distritoSeleccionado = distrito
                self.selectorDistritoButton.configuration?.title = "📍 Zona de cobertura: \(distrito) ▾"
                self.otroDistritoTextField.isHidden = (distrito != "Otro distrito")
                if distrito != "Otro distrito" {
                    self.otroDistritoTextField.text = ""
                }
                self.configurarMenuDistritos()
            }
        }
        selectorDistritoButton.menu = UIMenu(title: "Selecciona distrito de cobertura", children: acciones)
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

        tarifaTextField.delegate = self
        experienciaTextField.delegate = self
        tarifaTextField.addTarget(self, action: #selector(recalcularGananciaNeta), for: .editingChanged)

        switchPaseo.onTintColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0)
        switchDomicilio.onTintColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0)
        switchGuarderia.onTintColor = UIColor(red: 0.18, green: 0.62, blue: 0.42, alpha: 1.0)

        [
            crearSeccion("Modalidades que ofreces"),
            crearFilaSwitch(titulo: "🐕 Paseo de perros", subtitulo: "Caminatas por parques y zonas cercanas", control: switchPaseo),
            crearFilaSwitch(titulo: "🏠 Cuidado a domicilio", subtitulo: "Atención en la casa del dueño", control: switchDomicilio),
            crearFilaSwitch(titulo: "🏡 Guardería", subtitulo: "Hospedaje diurno en tu hogar", control: switchGuarderia),
            crearSeccion("Tarifa y Cobertura"),
            selectorDistritoButton,
            otroDistritoTextField,
            tarifaTextField,
            gananciaNetaLabel,
            crearSeccion("Experiencia Profesional"),
            experienciaTextField,
            biografiaTextField,
            botonGuardar
        ].forEach { stackView.addArrangedSubview($0) }

        botonGuardar.addTarget(self, action: #selector(guardarCambios), for: .touchUpInside)

        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        view.addGestureRecognizer(tap)
    }

    private func crearSeccion(_ texto: String) -> UILabel {
        let l = UILabel()
        l.text = texto
        l.font = .systemFont(ofSize: 15, weight: .bold)
        l.textColor = .label
        return l
    }

    private func crearFilaSwitch(titulo: String, subtitulo: String, control: UISwitch) -> UIView {
        let contenedor = UIView()
        contenedor.backgroundColor = .systemBackground
        contenedor.layer.cornerRadius = 10

        let lblTitulo = UILabel()
        lblTitulo.text = titulo
        lblTitulo.font = .systemFont(ofSize: 15, weight: .semibold)

        let lblSub = UILabel()
        lblSub.text = subtitulo
        lblSub.font = .systemFont(ofSize: 12)
        lblSub.textColor = .secondaryLabel

        let textos = UIStackView(arrangedSubviews: [lblTitulo, lblSub])
        textos.axis = .vertical
        textos.spacing = 2

        let fila = UIStackView(arrangedSubviews: [textos, control])
        fila.axis = .horizontal
        fila.alignment = .center
        fila.spacing = 12
        fila.translatesAutoresizingMaskIntoConstraints = false

        contenedor.addSubview(fila)
        NSLayoutConstraint.activate([
            fila.topAnchor.constraint(equalTo: contenedor.topAnchor, constant: 10),
            fila.leadingAnchor.constraint(equalTo: contenedor.leadingAnchor, constant: 14),
            fila.trailingAnchor.constraint(equalTo: contenedor.trailingAnchor, constant: -14),
            fila.bottomAnchor.constraint(equalTo: contenedor.bottomAnchor, constant: -10)
        ])
        return contenedor
    }

    private static func crearCampo(placeholder: String, teclado: UIKeyboardType = .default) -> UITextField {
        let tf = UITextField()
        tf.placeholder = placeholder
        tf.borderStyle = .roundedRect
        tf.backgroundColor = .systemBackground
        tf.keyboardType = teclado
        tf.heightAnchor.constraint(equalToConstant: 46).isActive = true
        return tf
    }

    @objc private func recalcularGananciaNeta() {
        let txt = (tarifaTextField.text ?? "").replacingOccurrences(of: ",", with: ".")
        let tarifa = Double(txt) ?? 0.0
        let neta = tarifa * 0.85
        gananciaNetaLabel.text = String(format: "Recibirás S/ %.2f por hora (después del 15 %% de comisión de plataforma).", neta)
    }

    // MARK: - Carga y Guardado en API

    private func cargarConfiguracionActual() {
        let esAdmin = CoreDataStack.shared.obtenerSesionActual()?.usuario.rol == .admin
        let parametros: [String: Any]? = esAdmin ? ["verComo": "cuidador"] : nil

        Task {
            do {
                let resumen: ResumenPerfil = try await APIClient.shared.solicitar(
                    endpoint: "/profile/summary",
                    parametros: parametros
                )
                await MainActor.run {
                    guard let perfil = resumen.perfilCuidador else { return }
                    let distrito = perfil.distrito ?? "Miraflores"
                    if self.distritosLima.contains(distrito) {
                        self.distritoSeleccionado = distrito
                        self.selectorDistritoButton.configuration?.title = "📍 Zona de cobertura: \(distrito) ▾"
                        self.otroDistritoTextField.isHidden = true
                    } else {
                        self.distritoSeleccionado = "Otro distrito"
                        self.selectorDistritoButton.configuration?.title = "📍 Zona de cobertura: Otro distrito ▾"
                        self.otroDistritoTextField.isHidden = false
                        self.otroDistritoTextField.text = distrito
                    }
                    self.configurarMenuDistritos()

                    self.tarifaTextField.text = String(format: "%.2f", perfil.tarifaHora)
                    self.experienciaTextField.text = "\(perfil.anosExperiencia)"
                    self.biografiaTextField.text = perfil.biografia ?? ""
                    self.switchPaseo.isOn = perfil.serviciosOfrecidos.contains("paseo")
                    self.switchDomicilio.isOn = perfil.serviciosOfrecidos.contains("cuidado_domicilio")
                    self.switchGuarderia.isOn = perfil.serviciosOfrecidos.contains("guarderia")
                    self.recalcularGananciaNeta()
                }
            } catch {
                await MainActor.run {
                    self.mostrarAlerta(titulo: "Aviso", mensaje: "No se pudo cargar tu configuración actual: \(error.localizedDescription)")
                }
            }
        }
    }

    @objc private func guardarCambios() {
        var servicios: [String] = []
        if switchPaseo.isOn { servicios.append("paseo") }
        if switchDomicilio.isOn { servicios.append("cuidado_domicilio") }
        if switchGuarderia.isOn { servicios.append("guarderia") }

        guard !servicios.isEmpty else {
            mostrarAlerta(titulo: "Selecciona un servicio", mensaje: "Debes activar al menos una modalidad de servicio.")
            return
        }

        let tarifaTxt = (tarifaTextField.text ?? "").replacingOccurrences(of: ",", with: ".")
        guard let tarifa = Double(tarifaTxt), tarifa > 0 else {
            mostrarAlerta(titulo: "Tarifa inválida", mensaje: "Ingresa una tarifa por hora mayor a S/ 0.00.")
            return
        }

        let distritoFinal: String
        if distritoSeleccionado == "Otro distrito" {
            let txt = otroDistritoTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !txt.isEmpty else {
                mostrarAlerta(titulo: "Distrito requerido", mensaje: "Escribe el distrito donde ofreces tus servicios.")
                return
            }
            distritoFinal = txt
        } else {
            distritoFinal = distritoSeleccionado
        }

        let experiencia = Int(experienciaTextField.text ?? "0") ?? 0
        let biografia = biografiaTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        let payload = SolicitudActualizarPerfilCuidador(
            biografia: biografia,
            anosExperiencia: experiencia,
            tarifaHora: tarifa,
            distrito: distritoFinal,
            serviciosOfrecidos: servicios
        )

        botonGuardar.isEnabled = false

        Task {
            do {
                let _: CuidadorDetalle = try await APIClient.shared.solicitarConCuerpoEncodable(
                    endpoint: "/sitters/me",
                    metodo: .put,
                    cuerpo: payload
                )
                await MainActor.run {
                    self.botonGuardar.isEnabled = true
                    self.mostrarAlerta(titulo: "¡Servicios Actualizados!", mensaje: "Tus modalidades, tarifa y distrito ya están visibles para los dueños.")
                }
            } catch {
                await MainActor.run {
                    self.botonGuardar.isEnabled = true
                    self.mostrarAlerta(titulo: "Error al guardar", mensaje: error.localizedDescription)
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

// MARK: - Validación Numérica (UITextFieldDelegate)

extension MisServiciosCuidadorViewController: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if string.isEmpty { return true }
        let actual = textField.text ?? ""
        guard let rango = Range(range, in: actual) else { return false }
        let resultado = actual.replacingCharacters(in: rango, with: string)

        if textField.tag == 201 {
            // Tarifa decimal (ej. 25.50)
            let permitidos = CharacterSet(charactersIn: "0123456789.,")
            guard permitidos.isSuperset(of: CharacterSet(charactersIn: string)) else { return false }
            let separadores = resultado.filter { $0 == "." || $0 == "," }.count
            return separadores <= 1 && resultado.count <= 7
        }

        if textField.tag == 202 {
            // Años de experiencia entero (0 - 50)
            let digitos = CharacterSet.decimalDigits
            return digitos.isSuperset(of: CharacterSet(charactersIn: string)) && resultado.count <= 2
        }

        return true
    }
}
