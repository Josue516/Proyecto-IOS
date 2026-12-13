import UIKit
import FirebaseAuth

final class LoginViewController: UIViewController {

    var alAutenticarExitosamente: (() -> Void)?

    private var esModoRegistro = false

    // MARK: - Elementos UI

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    private let logoImageView: UIImageView = {
        let iv = UIImageView(image: UIImage(systemName: "pawprint.fill"))
        iv.tintColor = .cpAzul
        iv.contentMode = .scaleAspectFit
        iv.heightAnchor.constraint(equalToConstant: 44).isActive = true
        return iv
    }()

    private let logoLabel: UILabel = {
        let label = UILabel()
        label.text = "CuidaPata"
        label.font = .cp(.largeTitle, .bold)
        label.textColor = .cpAzul
        label.textAlignment = .center
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    private lazy var logoStack: UIStackView = {
        let st = UIStackView(arrangedSubviews: [logoImageView, logoLabel])
        st.axis = .horizontal
        st.spacing = 8
        st.alignment = .center
        return st
    }()

    private let subtituloLabel: UILabel = {
        let label = EstiloCP.etiqueta("Cuidado y paseo de mascotas en Perú", .subheadline, .medium)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        return label
    }()

    private let selectorModoSegment: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["Iniciar Sesión", "Registrarse"])
        sc.selectedSegmentIndex = 0
        sc.selectedSegmentTintColor = .cpAzul
        sc.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        sc.setTitleTextAttributes([.foregroundColor: UIColor.cpTinta], for: .normal)
        return sc
    }()

    private let bienvenidaLabel = EstiloCP.etiqueta("Bienvenido de nuevo", .title2, .bold)
    private let descripcionLabel = EstiloCP.etiqueta("Ingresa con tu correo y contraseña.", .subheadline)

    // Campos con label, icono y validación (regex)
    private let nombreCampo = CampoFormularioCP(titulo: "Nombre completo", placeholder: "Ej. Gerald Gutierrez",
                                                regla: .nombre, icono: "person.fill")
    private let telefonoCampo = CampoFormularioCP(titulo: "Teléfono", placeholder: "Ej. 999888777",
                                                  regla: .telefono, icono: "phone.fill", teclado: .numberPad)
    private let distritoCampo = CampoFormularioCP(titulo: "Distrito en Lima", placeholder: "Ej. Miraflores",
                                                  regla: .distrito, icono: "mappin.and.ellipse")
    private let correoCampo = CampoFormularioCP(titulo: "Correo electrónico", placeholder: "nombre@correo.com",
                                                regla: .correo, icono: "envelope.fill", teclado: .emailAddress)
    private let contrasenaCampo = CampoFormularioCP(titulo: "Contraseña", placeholder: "Mínimo 6 caracteres",
                                                    regla: .contrasena, icono: "lock.fill", esSegura: true)

    private let selectorRolSegment: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["Soy Dueño", "Soy Cuidador"])
        sc.selectedSegmentIndex = 0
        sc.selectedSegmentTintColor = .cpAzul
        sc.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        sc.setTitleTextAttributes([.foregroundColor: UIColor.cpTinta], for: .normal)
        return sc
    }()

    private lazy var rolStack: UIStackView = {
        let st = UIStackView(arrangedSubviews: [EstiloCP.etiqueta("Tipo de cuenta", .footnote, .semibold), selectorRolSegment])
        st.axis = .vertical
        st.spacing = 6
        return st
    }()

    private lazy var formularioCard: UIStackView = {
        let card = EstiloCP.tarjeta([nombreCampo, telefonoCampo, distritoCampo, rolStack, correoCampo, contrasenaCampo])
        card.spacing = 14
        return card
    }()

    private let botonPrincipal: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Ingresar"
        EstiloCP.estilizar(&config, color: .cpAzul)
        config.buttonSize = .large
        return UIButton(configuration: config)
    }()

    private let indicadorCarga: UIActivityIndicatorView = {
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.hidesWhenStopped = true
        return spinner
    }()

    // MARK: - Ciclo de Vida

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .cpFondo
        configurarInterfaz()
        actualizarVisibilidadCampos()
    }

    private func configurarInterfaz() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        view.addSubview(scrollView)

        stackView.axis = .vertical
        stackView.spacing = 14
        stackView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stackView)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            // El contenido sube junto con el teclado para no tapar los campos.
            scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            stackView.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 32),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stackView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -32)
        ])

        let encabezado = UIStackView(arrangedSubviews: [bienvenidaLabel, descripcionLabel])
        encabezado.axis = .vertical
        encabezado.spacing = 2

        [logoStack, subtituloLabel, selectorModoSegment, encabezado,
         formularioCard, botonPrincipal, indicadorCarga].forEach {
            stackView.addArrangedSubview($0)
        }

        stackView.setCustomSpacing(4, after: logoStack)
        stackView.setCustomSpacing(24, after: subtituloLabel)
        stackView.setCustomSpacing(20, after: selectorModoSegment)
        stackView.setCustomSpacing(12, after: encabezado)
        stackView.setCustomSpacing(20, after: formularioCard)

        selectorModoSegment.addTarget(self, action: #selector(cambioModo), for: .valueChanged)
        botonPrincipal.addTarget(self, action: #selector(tocoBotonPrincipal), for: .touchUpInside)

        let tapGesto = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        tapGesto.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesto)
    }

    @objc private func cambioModo() {
        esModoRegistro = (selectorModoSegment.selectedSegmentIndex == 1)
        todosLosCampos.forEach { $0.ocultarError() }
        actualizarVisibilidadCampos()
    }

    private var todosLosCampos: [CampoFormularioCP] {
        [nombreCampo, telefonoCampo, distritoCampo, correoCampo, contrasenaCampo]
    }

    private func actualizarVisibilidadCampos() {
        nombreCampo.isHidden = !esModoRegistro
        telefonoCampo.isHidden = !esModoRegistro
        distritoCampo.isHidden = !esModoRegistro
        rolStack.isHidden = !esModoRegistro
        botonPrincipal.configuration?.title = esModoRegistro ? "Crear Cuenta" : "Ingresar"
        bienvenidaLabel.text = esModoRegistro ? "Crea tu cuenta" : "Bienvenido de nuevo"
        descripcionLabel.text = esModoRegistro
            ? "Completa tus datos para empezar a usar CuidaPata."
            : "Ingresa con tu correo y contraseña."
    }

    // MARK: - Lógica de Autenticación

    @objc private func tocoBotonPrincipal() {
        view.endEditing(true)

        // Se validan todos los campos visibles para mostrar cada error a la vez.
        let campos = esModoRegistro
            ? [nombreCampo, telefonoCampo, distritoCampo, correoCampo, contrasenaCampo]
            : [correoCampo, contrasenaCampo]
        let validos = campos.map { $0.validar() }
        guard !validos.contains(false) else {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            return
        }

        let correo = correoCampo.valorLimpio
        let contrasena = contrasenaCampo.valorLimpio
        let nombre = nombreCampo.valorLimpio
        let telefono = telefonoCampo.valorLimpio
        let distrito = distritoCampo.valorLimpio

        alternarCarga(true)

        Task {
            do {
                let firebaseUid: String
                if esModoRegistro {
                    let resultado = try await Auth.auth().createUser(withEmail: correo, password: contrasena)
                    firebaseUid = resultado.user.uid
                } else {
                    let resultado = try await Auth.auth().signIn(withEmail: correo, password: contrasena)
                    firebaseUid = resultado.user.uid
                }

                let rolSeleccionado: RolUsuario? = esModoRegistro
                    ? (selectorRolSegment.selectedSegmentIndex == 0 ? .dueno : .cuidador)
                    : nil

                let respuesta = try await APIClient.shared.sincronizarFirebase(
                    firebaseUid: firebaseUid,
                    correo: correo,
                    nombreCompleto: esModoRegistro ? nombre : nil,
                    rol: rolSeleccionado,
                    distrito: esModoRegistro ? distrito : nil,
                    telefono: esModoRegistro ? telefono : nil
                )

                CoreDataStack.shared.guardarSesion(token: respuesta.token, usuario: respuesta.usuario)

                await MainActor.run {
                    self.alternarCarga(false)
                    self.alAutenticarExitosamente?()
                }
            } catch {
                await MainActor.run {
                    self.alternarCarga(false)
                    self.mostrarAlerta(titulo: "Error de autenticación", mensaje: error.localizedDescription)
                }
            }
        }
    }

    private func alternarCarga(_ cargando: Bool) {
        botonPrincipal.isEnabled = !cargando
        cargando ? indicadorCarga.startAnimating() : indicadorCarga.stopAnimating()
    }
}
