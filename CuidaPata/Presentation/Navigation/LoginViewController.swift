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
        iv.tintColor = .systemTeal
        iv.contentMode = .scaleAspectFit
        iv.heightAnchor.constraint(equalToConstant: 44).isActive = true
        return iv
    }()

    private let logoLabel: UILabel = {
        let label = UILabel()
        label.text = "CuidaPata"
        label.font = .systemFont(ofSize: 32, weight: .bold)
        label.textColor = .systemTeal
        label.textAlignment = .center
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
        let label = UILabel()
        label.text = "Cuidado y paseo de mascotas en Perú"
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        return label
    }()

    private let selectorModoSegment: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["Iniciar Sesión", "Registrarse"])
        sc.selectedSegmentIndex = 0
        return sc
    }()

    private let nombreTextField = LoginViewController.crearCampoTexto(placeholder: "Nombre completo")
    private let telefonoTextField = LoginViewController.crearCampoTexto(placeholder: "Teléfono (ej. 999888777)", teclado: .phonePad)
    private let distritoTextField = LoginViewController.crearCampoTexto(placeholder: "Distrito en Lima (ej. Miraflores)")

    private let selectorRolSegment: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["Soy Dueño", "Soy Cuidador"])
        sc.selectedSegmentIndex = 0
        return sc
    }()

    private let correoTextField = LoginViewController.crearCampoTexto(placeholder: "Correo electrónico", teclado: .emailAddress)
    private let contrasenaTextField = LoginViewController.crearCampoTexto(placeholder: "Contraseña (mín. 6 caracteres)", esSegura: true)

    private let botonPrincipal: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Ingresar"
        config.baseBackgroundColor = .systemTeal
        config.cornerStyle = .medium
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
        view.backgroundColor = .systemBackground
        configurarInterfaz()
        actualizarVisibilidadCampos()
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

            stackView.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 32),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stackView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -32)
        ])

        [logoStack, subtituloLabel, selectorModoSegment,
         nombreTextField, telefonoTextField, distritoTextField, selectorRolSegment,
         correoTextField, contrasenaTextField, botonPrincipal, indicadorCarga].forEach {
            stackView.addArrangedSubview($0)
        }

        stackView.setCustomSpacing(4, after: logoStack)
        stackView.setCustomSpacing(24, after: subtituloLabel)

        selectorModoSegment.addTarget(self, action: #selector(cambioModo), for: .valueChanged)
        botonPrincipal.addTarget(self, action: #selector(tocoBotonPrincipal), for: .touchUpInside)

        let tapGesto = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        view.addGestureRecognizer(tapGesto)
    }

    @objc private func cambioModo() {
        esModoRegistro = (selectorModoSegment.selectedSegmentIndex == 1)
        actualizarVisibilidadCampos()
    }

    private func actualizarVisibilidadCampos() {
        nombreTextField.isHidden = !esModoRegistro
        telefonoTextField.isHidden = !esModoRegistro
        distritoTextField.isHidden = !esModoRegistro
        selectorRolSegment.isHidden = !esModoRegistro
        botonPrincipal.configuration?.title = esModoRegistro ? "Crear Cuenta" : "Ingresar"
    }

    // MARK: - Lógica de Autenticación

    @objc private func tocoBotonPrincipal() {
        guard let correo = correoTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !correo.isEmpty,
              let contrasena = contrasenaTextField.text, contrasena.count >= 6 else {
            mostrarAlerta(titulo: "Datos incompletos", mensaje: "Ingresa un correo válido y una contraseña de al menos 6 caracteres.")
            return
        }

        if esModoRegistro {
            guard let nombre = nombreTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !nombre.isEmpty else {
                mostrarAlerta(titulo: "Falta tu nombre", mensaje: "Por favor ingresa tu nombre completo.")
                return
            }
        }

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
                    nombreCompleto: esModoRegistro ? nombreTextField.text : nil,
                    rol: rolSeleccionado,
                    distrito: esModoRegistro ? distritoTextField.text : nil,
                    telefono: esModoRegistro ? telefonoTextField.text : nil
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



    private static func crearCampoTexto(placeholder: String, teclado: UIKeyboardType = .default, esSegura: Bool = false) -> UITextField {
        let tf = UITextField()
        tf.placeholder = placeholder
        tf.borderStyle = .roundedRect
        tf.keyboardType = teclado
        tf.autocapitalizationType = (teclado == .emailAddress || esSegura) ? .none : .words
        tf.autocorrectionType = .no
        tf.isSecureTextEntry = esSegura
        tf.heightAnchor.constraint(equalToConstant: 46).isActive = true
        return tf
    }
}
