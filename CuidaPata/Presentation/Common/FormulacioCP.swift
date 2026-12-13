import UIKit

// MARK: - Reglas de validación

/// Reglas de entrada y validación (regex) compartidas por los formularios.
/// - `permite(_:)` filtra lo que el usuario puede escribir (o pegar) en el teclado.
/// - `patron` valida el valor final cuando se presiona el botón.
enum ReglaCP {
    case nombre, telefono, distrito, correo, contrasena, ultimos4

    var maxLongitud: Int {
        switch self {
        case .nombre: return 60
        case .telefono: return 9
        case .ultimos4: return 4
        case .distrito: return 40
        case .correo: return 100
        case .contrasena: return 64
        }
    }

    /// Caracteres que se aceptan mientras se escribe.
    func permite(_ c: Character) -> Bool {
        switch self {
        case .nombre, .distrito:
            return c.isLetter || c == " " || c == "'" || c == "’" || c == "-"
        case .telefono, .ultimos4:
            return ("0"..."9").contains(c)
        case .correo:
            return c.isASCII && !c.isWhitespace
        case .contrasena:
            return !c.isNewline
        }
    }

    /// Expresión regular que debe cumplir el valor completo.
    var patron: String {
        switch self {
        // Solo letras (con tildes y ñ), separadas por un espacio, guion o apóstrofe. Mínimo 2 letras.
        case .nombre: return #"^(?=(?:.*\p{L}){2})\p{L}(?:[ '’\-]?\p{L})+$"#
        // Celular peruano: 9 dígitos y empieza con 9.
        case .telefono: return #"^9[0-9]{8}$"#
        // Solo letras (con tildes y ñ). Mínimo 3 letras.
        case .distrito: return #"^(?=(?:.*\p{L}){3})\p{L}(?:[ '’\-]?\p{L})+$"#
        case .correo: return #"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$"#
        case .contrasena: return #"^.{6,64}$"#
        // Últimos 4 dígitos de una tarjeta.
        case .ultimos4: return #"^[0-9]{4}$"#
        }
    }

    var mensajeVacio: String {
        switch self {
        case .nombre: return "Ingresa tu nombre completo."
        case .telefono: return "Ingresa tu número de teléfono."
        case .distrito: return "Ingresa tu distrito."
        case .correo: return "Ingresa tu correo electrónico."
        case .contrasena: return "Ingresa tu contraseña."
        case .ultimos4: return "Ingresa los últimos 4 dígitos."
        }
    }

    var mensajeInvalido: String {
        switch self {
        case .nombre: return "Usa solo letras (mínimo 2). Sin números ni símbolos."
        case .telefono: return "Debe tener 9 dígitos y empezar con 9 (ej. 999888777)."
        case .distrito: return "Usa solo letras (mínimo 3). Sin números ni símbolos."
        case .correo: return "Ingresa un correo válido (ej. nombre@correo.com)."
        case .contrasena: return "Debe tener entre 6 y 64 caracteres."
        case .ultimos4: return "Deben ser exactamente 4 dígitos."
        }
    }

    /// Limpia el texto antes de validarlo o enviarlo (la contraseña nunca se modifica).
    func normalizar(_ texto: String) -> String {
        switch self {
        case .contrasena:
            return texto
        case .nombre, .distrito:
            let limpio = texto.precomposedStringWithCanonicalMapping.trimmingCharacters(in: .whitespacesAndNewlines)
            return limpio.split(separator: " ").joined(separator: " ")
        case .telefono, .correo, .ultimos4:
            return texto.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    func esValido(_ texto: String) -> Bool {
        normalizar(texto).range(of: patron, options: .regularExpression) != nil
    }
}

// MARK: - Campo con label, icono y mensaje de error

/// Campo de formulario: label arriba, campo con icono y mensaje de error debajo.
/// Bloquea los caracteres no permitidos mientras se escribe o pega y valida con regex.
final class CampoFormularioCP: UIStackView, UITextFieldDelegate {

    let campo = UITextField()
    private let regla: ReglaCP
    private let errorLabel = EstiloCP.etiqueta("", .caption1, .regular)

    /// Valor ya limpio (sin espacios sobrantes), listo para enviar.
    var valorLimpio: String { regla.normalizar(campo.text ?? "") }
    var tieneError: Bool { !errorLabel.isHidden }

    init(titulo: String, placeholder: String, regla: ReglaCP, icono: String,
         teclado: UIKeyboardType = .default, esSegura: Bool = false) {
        self.regla = regla
        super.init(frame: .zero)

        axis = .vertical
        spacing = 6

        let tituloLabel = EstiloCP.etiqueta(titulo, .footnote, .semibold)

        campo.placeholder = placeholder
        campo.borderStyle = .roundedRect
        campo.keyboardType = teclado
        campo.isSecureTextEntry = esSegura
        campo.autocorrectionType = .no
        campo.spellCheckingType = .no
        campo.autocapitalizationType = (regla == .nombre || regla == .distrito) ? .words : .none
        campo.clearButtonMode = esSegura ? .never : .whileEditing
        campo.returnKeyType = .done
        campo.delegate = self
        campo.accessibilityLabel = titulo
        campo.layer.cornerRadius = 8
        campo.layer.borderColor = UIColor.systemRed.cgColor
        campo.heightAnchor.constraint(equalToConstant: 46).isActive = true
        switch regla {
        case .nombre: campo.textContentType = .name
        case .telefono: campo.textContentType = .telephoneNumber
        case .correo: campo.textContentType = .emailAddress
        default: break
        }

        let imagen = UIImageView(image: UIImage(systemName: icono))
        imagen.tintColor = .cpAzul
        imagen.contentMode = .scaleAspectFit
        imagen.frame = CGRect(x: 10, y: 0, width: 20, height: 46)
        let contenedor = UIView(frame: CGRect(x: 0, y: 0, width: 36, height: 46))
        contenedor.addSubview(imagen)
        campo.leftView = contenedor
        campo.leftViewMode = .always

        errorLabel.textColor = .systemRed
        errorLabel.isHidden = true

        [tituloLabel, campo, errorLabel].forEach { addArrangedSubview($0) }

        campo.addTarget(self, action: #selector(alEditar), for: .editingChanged)
        campo.addTarget(self, action: #selector(alTerminarEdicion), for: .editingDidEnd)
    }

    required init(coder: NSCoder) { fatalError("init(coder:) no implementado") }

    // MARK: Validación

    /// Valida el campo y muestra el error debajo si no cumple la regla.
    @discardableResult
    func validar() -> Bool {
        let texto = campo.text ?? ""
        if regla.normalizar(texto).isEmpty {
            mostrarError(regla.mensajeVacio)
            return false
        }
        guard regla.esValido(texto) else {
            mostrarError(regla.mensajeInvalido)
            return false
        }
        ocultarError()
        return true
    }

    func mostrarError(_ mensaje: String) {
        errorLabel.text = mensaje
        errorLabel.isHidden = false
        campo.layer.borderWidth = 1
    }

    func ocultarError() {
        errorLabel.isHidden = true
        campo.layer.borderWidth = 0
    }

    @objc private func alEditar() {
        if tieneError { ocultarError() }
    }

    @objc private func alTerminarEdicion() {
        // Al salir del campo se valida solo si el usuario escribió algo.
        if !(campo.text ?? "").isEmpty { validar() }
    }

    // MARK: UITextFieldDelegate

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let actual = textField.text, let rango = Range(range, in: actual) else { return false }
        if string.isEmpty { return true } // borrar siempre se permite

        let espacio = regla.maxLongitud - (actual.count - actual[rango].count)
        guard espacio > 0 else { return false }

        let insertado = String(String(string.filter { regla.permite($0) }).prefix(espacio))
        if insertado == string { return true }
        guard !insertado.isEmpty else { return false }

        // Texto pegado o parcialmente válido: se inserta solo la parte permitida.
        textField.text = actual.replacingCharacters(in: rango, with: insertado)
        if let posicion = textField.position(from: textField.beginningOfDocument,
                                             offset: range.location + insertado.utf16.count) {
            textField.selectedTextRange = textField.textRange(from: posicion, to: posicion)
        }
        textField.sendActions(for: .editingChanged)
        return false
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
