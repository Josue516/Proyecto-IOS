import UIKit

final class ReporteViewController: UIViewController {


    var alEnviar: ((String) -> Void)?

    private let maxMensaje = 300

    private let scrollView = UIScrollView()
    private let contenido = UIStackView()

    private let mensajeView = UITextView()
    private let placeholderLabel = EstiloCP.etiqueta("Ej. Ya salimos al parque, tomó agua y está tranquilo", .body)
    private let contadorLabel = EstiloCP.etiqueta("0/300", .caption1)

    private let botonEnviar = UIButton(type: .system)
    private let botonCancelar = UIButton(type: .system)

    init() {
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .pageSheet
        if let hoja = sheetPresentationController {
            let compacto = UISheetPresentationController.Detent.custom(identifier: UISheetPresentationController.Detent.Identifier("cp.reporte")) { contexto in
                min(560, contexto.maximumDetentValue)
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
        actualizarBoton()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        mensajeView.layer.borderColor = UIColor.cpCielo.resolvedColor(with: traitCollection).cgColor
    }

    private func construirInterfaz() {
        // Encabezado
        let icono = UIImageView(image: UIImage(systemName: "bubble.left.fill",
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
        iconoFila.axis = .vertical
        iconoFila.alignment = .center

        let titulo = EstiloCP.etiqueta("Nueva Actualización", .title2, .bold)
        let subtitulo = EstiloCP.etiqueta("Escribe un reporte breve para que el dueño sepa cómo va el servicio.", .subheadline)
        subtitulo.textColor = .secondaryLabel
        [titulo, subtitulo].forEach { $0.textAlignment = .center }

        // Mensaje
        let mensajeTitulo = EstiloCP.etiqueta("Mensaje para el dueño", .subheadline, .semibold)
        mensajeView.font = .cp(.body)
        mensajeView.adjustsFontForContentSizeCategory = true
        mensajeView.textColor = .cpTinta
        mensajeView.backgroundColor = .cpTarjeta
        mensajeView.layer.cornerRadius = 16
        mensajeView.layer.borderWidth = 1
        mensajeView.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        mensajeView.returnKeyType = .done
        mensajeView.delegate = self
        mensajeView.accessibilityLabel = "Mensaje para el dueño"

        placeholderLabel.textColor = .placeholderText
        placeholderLabel.font = .cp(.body)

        let caja = UIView()
        caja.addSubview(mensajeView)
        caja.addSubview(placeholderLabel)
        mensajeView.translatesAutoresizingMaskIntoConstraints = false
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            mensajeView.topAnchor.constraint(equalTo: caja.topAnchor),
            mensajeView.bottomAnchor.constraint(equalTo: caja.bottomAnchor),
            mensajeView.leadingAnchor.constraint(equalTo: caja.leadingAnchor),
            mensajeView.trailingAnchor.constraint(equalTo: caja.trailingAnchor),
            caja.heightAnchor.constraint(greaterThanOrEqualToConstant: 140),
            placeholderLabel.topAnchor.constraint(equalTo: caja.topAnchor, constant: 12),
            placeholderLabel.leadingAnchor.constraint(equalTo: caja.leadingAnchor, constant: 15),
            placeholderLabel.trailingAnchor.constraint(equalTo: caja.trailingAnchor, constant: -15)
        ])

        contadorLabel.textAlignment = .right
        contadorLabel.textColor = .secondaryLabel

        [iconoFila, titulo, subtitulo, mensajeTitulo, caja, contadorLabel].forEach { contenido.addArrangedSubview($0) }
        contenido.axis = .vertical
        contenido.spacing = 8
        contenido.setCustomSpacing(12, after: iconoFila)
        contenido.setCustomSpacing(18, after: subtitulo)
        contenido.setCustomSpacing(6, after: mensajeTitulo)
        contenido.translatesAutoresizingMaskIntoConstraints = false

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        scrollView.alwaysBounceVertical = false
        scrollView.addSubview(contenido)
        view.addSubview(scrollView)

        // Botones fijos abajo (suben junto con el teclado)
        var configEnviar = UIButton.Configuration.filled()
        configEnviar.title = "Enviar al Dueño"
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

    private func actualizarBoton() {
        botonEnviar.isEnabled = !mensajeView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @objc private func enviar() {
        let mensaje = mensajeView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mensaje.isEmpty else { return }
        let accion = alEnviar
        dismiss(animated: true) { accion?(mensaje) }
    }

    @objc private func cancelar() {
        dismiss(animated: true)
    }
}

// MARK: - UITextViewDelegate

extension ReporteViewController: UITextViewDelegate {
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
        return actual.replacingCharacters(in: range, with: text).count <= maxMensaje
    }

    func textViewDidChange(_ textView: UITextView) {
        placeholderLabel.isHidden = !textView.text.isEmpty
        contadorLabel.text = "\(textView.text.count)/\(maxMensaje)"
        actualizarBoton()
    }
}
