import UIKit

final class CalificacionViewController: UIViewController {

    /// Se llama después de cerrar el modal con (estrellas 1...5, comentario).
    var alEnviar: ((Int, String) -> Void)?

    private let tituloTexto: String
    private let subtituloTexto: String
    private let placeholderComentario: String
    private let maxComentario = 200
    private var puntuacion = 0

    private static let descripciones = [
        1: "Muy malo", 2: "Podría mejorar", 3: "Aceptable", 4: "Muy bueno", 5: "¡Excelente!"
    ]

    // MARK: - Elementos UI

    private let scrollView = UIScrollView()
    private let contenido = UIStackView()

    private lazy var botonesEstrella: [UIButton] = (1...5).map { valor in
        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: "star")
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 34, weight: .regular)
        config.baseForegroundColor = .cpAzul
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 6)
        let boton = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
            self?.elegir(valor)
        })
        boton.accessibilityLabel = valor == 1 ? "1 estrella" : "\(valor) estrellas"
        return boton
    }

    private let puntuacionLabel = EstiloCP.etiqueta("Toca una estrella para calificar", .headline, .semibold)

    private let comentarioView = UITextView()
    private let placeholderLabel = EstiloCP.etiqueta("", .body)
    private let contadorLabel = EstiloCP.etiqueta("0/200", .caption1)

    private let botonEnviar = UIButton(type: .system)
    private let botonCancelar = UIButton(type: .system)

    // MARK: - Ciclo de vida

    init(titulo: String, subtitulo: String, placeholderComentario: String) {
        self.tituloTexto = titulo
        self.subtituloTexto = subtitulo
        self.placeholderComentario = placeholderComentario
        super.init(nibName: nil, bundle: nil)

        modalPresentationStyle = .pageSheet
        if let hoja = sheetPresentationController {
            let compacto = UISheetPresentationController.Detent.custom(identifier: UISheetPresentationController.Detent.Identifier("cp.calificar")) { contexto in
                min(620, contexto.maximumDetentValue)
            }
            hoja.detents = [compacto, .large()]
            hoja.selectedDetentIdentifier = compacto.identifier
            hoja.prefersGrabberVisible = true
            hoja.preferredCornerRadius = 28
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .cpFondo
        construirInterfaz()
        actualizarEstrellas()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Los colores dinámicos no se actualizan solos en CGColor (modo claro/oscuro).
        comentarioView.layer.borderColor = UIColor.cpCielo.resolvedColor(with: traitCollection).cgColor
    }

    // MARK: - Construcción

    private func construirInterfaz() {
        // Encabezado: icono, título y subtítulo
        let icono = UIImageView(image: UIImage(systemName: "star.fill",
                                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 26, weight: .semibold)))
        icono.tintColor = .cpAzul
        icono.contentMode = .center
        icono.backgroundColor = .cpCielo
        icono.layer.cornerRadius = 32
        icono.clipsToBounds = true
        icono.translatesAutoresizingMaskIntoConstraints = false
        icono.widthAnchor.constraint(equalToConstant: 64).isActive = true
        icono.heightAnchor.constraint(equalToConstant: 64).isActive = true
        let iconoFila = UIStackView(arrangedSubviews: [icono])
        iconoFila.alignment = .center
        iconoFila.axis = .vertical

        let titulo = EstiloCP.etiqueta(tituloTexto, .title2, .bold)
        let subtitulo = EstiloCP.etiqueta(subtituloTexto, .subheadline)
        subtitulo.textColor = .secondaryLabel
        [titulo, subtitulo, puntuacionLabel].forEach { $0.textAlignment = .center }

        // Estrellas
        let estrellasStack = UIStackView(arrangedSubviews: botonesEstrella)
        estrellasStack.spacing = 6
        estrellasStack.alignment = .center
        estrellasStack.distribution = .equalCentering
        let estrellasFila = UIStackView(arrangedSubviews: [estrellasStack])
        estrellasFila.alignment = .center
        estrellasFila.axis = .vertical

        // Tarjeta de estrellas
        let tarjetaPuntuacion = EstiloCP.tarjeta([estrellasFila, puntuacionLabel], color: .cpTarjeta)

        // Comentario
        let comentarioTitulo = EstiloCP.etiqueta("Comentario (opcional)", .subheadline, .semibold)
        configurarComentario()
        let comentarioCaja = UIView()
        comentarioCaja.addSubview(comentarioView)
        comentarioCaja.addSubview(placeholderLabel)
        comentarioView.translatesAutoresizingMaskIntoConstraints = false
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            comentarioView.topAnchor.constraint(equalTo: comentarioCaja.topAnchor),
            comentarioView.bottomAnchor.constraint(equalTo: comentarioCaja.bottomAnchor),
            comentarioView.leadingAnchor.constraint(equalTo: comentarioCaja.leadingAnchor),
            comentarioView.trailingAnchor.constraint(equalTo: comentarioCaja.trailingAnchor),
            comentarioCaja.heightAnchor.constraint(greaterThanOrEqualToConstant: 110),
            placeholderLabel.topAnchor.constraint(equalTo: comentarioCaja.topAnchor, constant: 12),
            placeholderLabel.leadingAnchor.constraint(equalTo: comentarioCaja.leadingAnchor, constant: 15),
            placeholderLabel.trailingAnchor.constraint(equalTo: comentarioCaja.trailingAnchor, constant: -15)
        ])
        placeholderLabel.text = placeholderComentario
        placeholderLabel.textColor = .placeholderText
        placeholderLabel.font = .cp(.body)

        contadorLabel.textAlignment = .right
        contadorLabel.textColor = .secondaryLabel

        [iconoFila, titulo, subtitulo, tarjetaPuntuacion, comentarioTitulo, comentarioCaja, contadorLabel]
            .forEach { contenido.addArrangedSubview($0) }
        contenido.axis = .vertical
        contenido.spacing = 8
        contenido.setCustomSpacing(12, after: iconoFila)
        contenido.setCustomSpacing(16, after: subtitulo)
        contenido.setCustomSpacing(18, after: tarjetaPuntuacion)
        contenido.setCustomSpacing(6, after: comentarioTitulo)
        contenido.translatesAutoresizingMaskIntoConstraints = false

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        scrollView.alwaysBounceVertical = false
        scrollView.addSubview(contenido)
        view.addSubview(scrollView)

        // Botones fijos abajo (suben junto con el teclado)
        var configEnviar = UIButton.Configuration.filled()
        configEnviar.title = "Enviar Calificación"
        configEnviar.image = UIImage(systemName: "paperplane.fill")
        configEnviar.imagePadding = 8
        EstiloCP.estilizar(&configEnviar, color: .cpAzul)
        configEnviar.buttonSize = .large
        botonEnviar.configuration = configEnviar
        botonEnviar.addTarget(self, action: #selector(enviar), for: .touchUpInside)

        var configCancelar = UIButton.Configuration.filled()
        configCancelar.title = "Cancelar"
        EstiloCP.estilizar(&configCancelar, color: .cpCielo)
        configCancelar.buttonSize = .large
        botonCancelar.configuration = configCancelar
        botonCancelar.addTarget(self, action: #selector(cancelar), for: .touchUpInside)

        let botones = UIStackView(arrangedSubviews: [botonEnviar, botonCancelar])
        botones.axis = .vertical
        botones.spacing = 10
        botones.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(botones)

        NSLayoutConstraint.activate([
            botones.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            botones.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            botones.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -12),

            scrollView.topAnchor.constraint(equalTo: view.topAnchor, constant: 28),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: botones.topAnchor, constant: -8),

            contenido.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 8),
            contenido.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -8),
            contenido.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 24),
            contenido.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -24)
        ])
    }

    private func configurarComentario() {
        comentarioView.font = .cp(.body)
        comentarioView.adjustsFontForContentSizeCategory = true
        comentarioView.textColor = .cpTinta
        comentarioView.backgroundColor = .cpTarjeta
        comentarioView.layer.cornerRadius = 16
        comentarioView.layer.borderWidth = 1
        comentarioView.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        comentarioView.returnKeyType = .done
        comentarioView.delegate = self
        comentarioView.accessibilityLabel = "Comentario opcional"
    }

    // MARK: - Acciones

    private func elegir(_ valor: Int) {
        puntuacion = valor
        view.endEditing(true)
        UISelectionFeedbackGenerator().selectionChanged()
        actualizarEstrellas()
        // Pequeño "salto" en la estrella tocada
        let boton = botonesEstrella[valor - 1]
        boton.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.45, initialSpringVelocity: 6) {
            boton.transform = .identity
        }
    }

    private func actualizarEstrellas() {
        for (indice, boton) in botonesEstrella.enumerated() {
            let activa = (indice + 1) <= puntuacion
            boton.configuration?.image = UIImage(systemName: activa ? "star.fill" : "star")
            boton.accessibilityTraits = (indice + 1) == puntuacion ? [.button, .selected] : .button
        }
        if puntuacion == 0 {
            puntuacionLabel.text = "Toca una estrella para calificar"
            puntuacionLabel.textColor = .cpTinta
        } else {
            puntuacionLabel.text = "\(puntuacion) / 5 · \(Self.descripciones[puntuacion] ?? "")"
            puntuacionLabel.textColor = .cpAzul
        }
        botonEnviar.isEnabled = puntuacion >= 1
    }

    @objc private func enviar() {
        guard (1...5).contains(puntuacion) else { return }
        let comentario = comentarioView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let estrellas = puntuacion
        let accion = alEnviar
        dismiss(animated: true) { accion?(estrellas, comentario) }
    }

    @objc private func cancelar() {
        dismiss(animated: true)
    }
}

// MARK: - UITextViewDelegate (comentario)

extension CalificacionViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        // Con el teclado abierto se expande la hoja para ver todo el contenido.
        sheetPresentationController?.animateChanges {
            sheetPresentationController?.selectedDetentIdentifier = .large
        }
    }

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        if text == "\n" {
            textView.resignFirstResponder()
            return false
        }
        let actual = textView.text as NSString
        let nuevo = actual.replacingCharacters(in: range, with: text)
        return nuevo.count <= maxComentario
    }

    func textViewDidChange(_ textView: UITextView) {
        placeholderLabel.isHidden = !textView.text.isEmpty
        contadorLabel.text = "\(textView.text.count)/\(maxComentario)"
    }
}
