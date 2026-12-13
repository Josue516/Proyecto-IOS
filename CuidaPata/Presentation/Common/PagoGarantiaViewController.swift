import UIKit

final class PagoGarantiaViewController: UIViewController {


    var alConfirmar: ((String, String, String) -> Void)?

    private let total: Double

    // MARK: - Elementos UI

    private let scrollView = UIScrollView()
    private let contenido = UIStackView()

    private let selectorMetodo: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["Tarjeta", "Yape"])
        sc.selectedSegmentIndex = 0
        sc.selectedSegmentTintColor = .cpAzul
        sc.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        sc.setTitleTextAttributes([.foregroundColor: UIColor.cpTinta], for: .normal)
        return sc
    }()

    private let titularCampo = CampoFormularioCP(titulo: "Titular", placeholder: "Como aparece en tu tarjeta o Yape",
                                                 regla: .nombre, icono: "person.fill")
    private let tarjetaCampo = CampoFormularioCP(titulo: "Últimos 4 dígitos de la tarjeta", placeholder: "Ej. 4242",
                                                 regla: .ultimos4, icono: "creditcard.fill", teclado: .numberPad)
    private let yapeCampo = CampoFormularioCP(titulo: "Número de Yape", placeholder: "Ej. 999888777",
                                              regla: .telefono, icono: "iphone", teclado: .numberPad)

    private let botonConfirmar = UIButton(type: .system)
    private let botonCancelar = UIButton(type: .system)

    private var esYape: Bool { selectorMetodo.selectedSegmentIndex == 1 }

    // MARK: - Ciclo de vida

    init(total: Double) {
        self.total = total
        super.init(nibName: nil, bundle: nil)

        modalPresentationStyle = .pageSheet
        if let hoja = sheetPresentationController {
            let compacto = UISheetPresentationController.Detent.custom(identifier: UISheetPresentationController.Detent.Identifier("cp.pago")) { contexto in
                min(680, contexto.maximumDetentValue)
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
        actualizarMetodo()
    }

    // MARK: - Construcción

    private func construirInterfaz() {
        // Encabezado
        let icono = UIImageView(image: UIImage(systemName: "lock.shield.fill",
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

        let titulo = EstiloCP.etiqueta("Pago en Garantía", .title2, .bold)
        let subtitulo = EstiloCP.etiqueta("Elige cómo pagarás. Guardaremos este método para tus próximas reservas.", .subheadline)
        subtitulo.textColor = .secondaryLabel
        [titulo, subtitulo].forEach { $0.textAlignment = .center }

        // Monto a retener
        let montoTitulo = EstiloCP.etiqueta("Monto a retener", .subheadline)
        let monto = EstiloCP.etiqueta(String(format: "S/ %.2f", total), .largeTitle, .bold)
        [montoTitulo, monto].forEach { $0.textAlignment = .center }
        let tarjetaMonto = EstiloCP.tarjeta([montoTitulo, monto], color: .cpMenta)

        // Formulario
        let metodoTitulo = EstiloCP.etiqueta("Método de pago", .footnote, .semibold)
        let metodoStack = UIStackView(arrangedSubviews: [metodoTitulo, selectorMetodo])
        metodoStack.axis = .vertical
        metodoStack.spacing = 6
        let formulario = EstiloCP.tarjeta([metodoStack, titularCampo, tarjetaCampo, yapeCampo])
        formulario.spacing = 14

        // Garantías
        let info = EstiloCP.tarjeta([
            EstiloCP.filaInfo("lock.fill", "Pago protegido", "Se libera al cuidador cuando finaliza el servicio."),
            EstiloCP.filaInfo("arrow.uturn.left.circle.fill", "Reembolso automático",
                              "Si el cuidador rechaza o cancelas antes del inicio.")
        ], color: .cpCielo)

        [iconoFila, titulo, subtitulo, tarjetaMonto, formulario, info].forEach { contenido.addArrangedSubview($0) }
        contenido.axis = .vertical
        contenido.spacing = 12
        contenido.setCustomSpacing(12, after: iconoFila)
        contenido.setCustomSpacing(18, after: subtitulo)
        contenido.translatesAutoresizingMaskIntoConstraints = false

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        scrollView.alwaysBounceVertical = false
        scrollView.addSubview(contenido)
        view.addSubview(scrollView)

        // Botones fijos abajo (suben junto con el teclado)
        var configConfirmar = UIButton.Configuration.filled()
        configConfirmar.title = "Guardar y Solicitar"
        configConfirmar.image = UIImage(systemName: "lock.fill")
        configConfirmar.imagePadding = 8
        EstiloCP.estilizar(&configConfirmar, color: .cpAzul)
        configConfirmar.buttonSize = .large
        botonConfirmar.configuration = configConfirmar

        var configCancelar = UIButton.Configuration.filled()
        configCancelar.title = "Cancelar"
        EstiloCP.estilizar(&configCancelar, color: .cpCielo)
        configCancelar.buttonSize = .large
        botonCancelar.configuration = configCancelar

        let botones = UIStackView(arrangedSubviews: [botonConfirmar, botonCancelar])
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

        selectorMetodo.addTarget(self, action: #selector(cambioMetodo), for: .valueChanged)
        botonConfirmar.addTarget(self, action: #selector(confirmar), for: .touchUpInside)
        botonCancelar.addTarget(self, action: #selector(cancelar), for: .touchUpInside)
        [titularCampo, tarjetaCampo, yapeCampo].forEach {
            $0.campo.addTarget(self, action: #selector(expandirHoja), for: .editingDidBegin)
        }
    }

    // MARK: - Acciones

    @objc private func cambioMetodo() {
        [titularCampo, tarjetaCampo, yapeCampo].forEach { $0.ocultarError() }
        view.endEditing(true)
        actualizarMetodo()
    }

    private func actualizarMetodo() {
        tarjetaCampo.isHidden = esYape
        yapeCampo.isHidden = !esYape
    }

    @objc private func expandirHoja() {
        // Con el teclado abierto se expande la hoja para ver todo el contenido.
        sheetPresentationController?.animateChanges {
            sheetPresentationController?.selectedDetentIdentifier = .large
        }
    }

    @objc private func confirmar() {
        view.endEditing(true)
        let campos = [titularCampo, esYape ? yapeCampo : tarjetaCampo]
        let validos = campos.map { $0.validar() }
        guard !validos.contains(false) else {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            return
        }

        let titular = titularCampo.valorLimpio
        let tipo: String
        let etiqueta: String
        if esYape {
            tipo = "billetera"
            etiqueta = "Yape • \(yapeCampo.valorLimpio)"
        } else {
            tipo = "tarjeta"
            etiqueta = "Tarjeta •••• \(tarjetaCampo.valorLimpio)"
        }

        let accion = alConfirmar
        dismiss(animated: true) { accion?(tipo, etiqueta, titular) }
    }

    @objc private func cancelar() {
        dismiss(animated: true)
    }
}
