import UIKit

final class ConfirmacionViewController: UIViewController {

    struct Detalle {
        let icono: String
        let titulo: String
        let valor: String
    }

    var alConfirmar: (() -> Void)?

    private let iconoNombre: String
    private let tituloTexto: String
    private let mensajeTexto: String
    private let montoTitulo: String
    private let montoTexto: String
    private let detalles: [Detalle]
    private let colorTema: UIColor
    private let textoConfirmar: String
    private let colorConfirmar: UIColor
    private let textoCancelar: String

    private let scrollView = UIScrollView()
    private let contenido = UIStackView()

    init(icono: String, titulo: String, mensaje: String,
         montoTitulo: String, monto: Double, detalles: [Detalle],
         colorTema: UIColor, textoConfirmar: String, colorConfirmar: UIColor, textoCancelar: String) {
        self.iconoNombre = icono
        self.tituloTexto = titulo
        self.mensajeTexto = mensaje
        self.montoTitulo = montoTitulo
        self.montoTexto = String(format: "S/ %.2f", monto)
        self.detalles = detalles
        self.colorTema = colorTema
        self.textoConfirmar = textoConfirmar
        self.colorConfirmar = colorConfirmar
        self.textoCancelar = textoCancelar
        super.init(nibName: nil, bundle: nil)

        modalPresentationStyle = .pageSheet
        if let hoja = sheetPresentationController {
            let compacto = UISheetPresentationController.Detent.custom(identifier: UISheetPresentationController.Detent.Identifier("cp.confirmar")) { contexto in
                min(600, contexto.maximumDetentValue)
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
    }

    private func construirInterfaz() {
        // Encabezado
        let icono = UIImageView(image: UIImage(systemName: iconoNombre,
                                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 26, weight: .semibold)))
        icono.tintColor = .cpTinta
        icono.contentMode = .center
        icono.backgroundColor = colorTema
        icono.layer.cornerRadius = 32
        icono.clipsToBounds = true
        icono.translatesAutoresizingMaskIntoConstraints = false
        icono.widthAnchor.constraint(equalToConstant: 64).isActive = true
        icono.heightAnchor.constraint(equalToConstant: 64).isActive = true
        let iconoFila = UIStackView(arrangedSubviews: [icono])
        iconoFila.axis = .vertical
        iconoFila.alignment = .center

        let titulo = EstiloCP.etiqueta(tituloTexto, .title2, .bold)
        let mensaje = EstiloCP.etiqueta(mensajeTexto, .subheadline)
        mensaje.textColor = .secondaryLabel
        [titulo, mensaje].forEach { $0.textAlignment = .center }

        // Monto
        let montoTituloLabel = EstiloCP.etiqueta(montoTitulo, .subheadline)
        let montoLabel = EstiloCP.etiqueta(montoTexto, .largeTitle, .bold)
        [montoTituloLabel, montoLabel].forEach { $0.textAlignment = .center }
        let tarjetaMonto = EstiloCP.tarjeta([montoTituloLabel, montoLabel], color: colorTema)

        // Qué va a pasar
        let tarjetaDetalles = EstiloCP.tarjeta(detalles.map { EstiloCP.filaInfo($0.icono, $0.titulo, $0.valor) },
                                               color: .cpTarjeta)

        [iconoFila, titulo, mensaje, tarjetaMonto, tarjetaDetalles].forEach { contenido.addArrangedSubview($0) }
        contenido.axis = .vertical
        contenido.spacing = 12
        contenido.setCustomSpacing(12, after: iconoFila)
        contenido.setCustomSpacing(18, after: mensaje)
        contenido.translatesAutoresizingMaskIntoConstraints = false

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = false
        scrollView.addSubview(contenido)
        view.addSubview(scrollView)

        // Botones fijos abajo
        var configConfirmar = UIButton.Configuration.filled()
        configConfirmar.title = textoConfirmar
        EstiloCP.estilizar(&configConfirmar, color: colorConfirmar)
        configConfirmar.buttonSize = .large
        let botonConfirmar = UIButton(configuration: configConfirmar)
        botonConfirmar.addTarget(self, action: #selector(confirmar), for: .touchUpInside)

        var configCancelar = UIButton.Configuration.filled()
        configCancelar.title = textoCancelar
        EstiloCP.estilizar(&configCancelar, color: .cpCielo)
        configCancelar.buttonSize = .large
        let botonCancelar = UIButton(configuration: configCancelar)
        botonCancelar.addTarget(self, action: #selector(cancelar), for: .touchUpInside)

        let botones = UIStackView(arrangedSubviews: [botonConfirmar, botonCancelar])
        botones.axis = .vertical
        botones.spacing = 10
        botones.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(botones)

        NSLayoutConstraint.activate([
            botones.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            botones.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            botones.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),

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

    @objc private func confirmar() {
        let accion = alConfirmar
        dismiss(animated: true) { accion?() }
    }

    @objc private func cancelar() {
        dismiss(animated: true)
    }
}
