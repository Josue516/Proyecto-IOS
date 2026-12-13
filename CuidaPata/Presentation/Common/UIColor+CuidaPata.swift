import UIKit

extension UIColor {
    private static func tono(_ claro: Int, _ oscuro: Int) -> UIColor {
        UIColor { rasgos in
            let v = rasgos.userInterfaceStyle == .dark ? oscuro : claro
            return UIColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255,
                           blue: CGFloat(v & 255) / 255, alpha: 1)
        }
    }
    static let cpAzul = tono(0x35759E, 0x4A8DB8)
    static let cpFondo = tono(0xF2F8FC, 0x121A22)
    static let cpTarjeta = tono(0xFFFFFF, 0x1D2833)
    static let cpTinta = tono(0x243B53, 0xE8F1F8)
    static let cpCielo = tono(0xD9ECF9, 0x233C50)
    static let cpMenta = tono(0xDDF3E8, 0x21413A)
    static let cpDurazno = tono(0xFFE9DC, 0x4A352C)
    static let cpLila = tono(0xEBE5FA, 0x36304C)
    /// Se conserva el nombre para que las pantallas UIKit adopten el nuevo azul.
    static let cuidaPataVerde = cpAzul
}

extension UIFont {
    /// Letra redondeada que respeta el tamaño de texto del usuario.
    static func cp(_ estilo: TextStyle, _ peso: Weight = .regular) -> UIFont {
        let base = UIFontDescriptor.preferredFontDescriptor(
            withTextStyle: estilo,
            compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)).pointSize
        let sistema = UIFont.systemFont(ofSize: base, weight: peso)
        let fuente = sistema.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: base) } ?? sistema
        return UIFontMetrics(forTextStyle: estilo).scaledFont(for: fuente)
    }
}

/// Componentes pastel compartidos por los perfiles.
enum EstiloCP {
    static func etiqueta(_ texto: String, _ estilo: UIFont.TextStyle = .body, _ peso: UIFont.Weight = .regular) -> UILabel {
        let l = UILabel()
        l.text = texto
        l.font = .cp(estilo, peso)
        l.textColor = .cpTinta
        l.numberOfLines = 0
        l.adjustsFontForContentSizeCategory = true
        return l
    }

    static func tarjeta(_ vistas: [UIView], color: UIColor = .cpTarjeta) -> UIStackView {
        let s = UIStackView(arrangedSubviews: vistas)
        s.axis = .vertical
        s.spacing = 10
        s.backgroundColor = color
        s.layer.cornerRadius = 22
        s.isLayoutMarginsRelativeArrangement = true
        s.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)
        return s
    }

    static func encabezado(nombre: String, correo: String, detalle: String) -> UIStackView {
        let iniciales = nombre.split(separator: " ").prefix(2).compactMap { $0.first }.map(String.init).joined()
        let textos = [etiqueta(iniciales, .largeTitle, .bold), etiqueta(nombre, .title2, .bold),
                      etiqueta(correo, .subheadline), etiqueta(detalle, .footnote, .semibold)]
        textos.forEach { $0.textAlignment = .center }
        textos[0].textColor = .cpAzul
        return tarjeta(textos, color: .cpCielo)
    }

    /// Dato destacado: al tocarlo alterna entre el título y su explicación.
    static func dato(icono: String, valor: String, titulo: String, detalle: String, color: UIColor) -> UIButton {
        func texto(_ t: String, _ f: UIFont) -> AttributedString {
            AttributedString(t, attributes: AttributeContainer([.font: f]))
        }
        var c = UIButton.Configuration.filled()
        c.baseBackgroundColor = color
        c.baseForegroundColor = .cpTinta
        c.image = UIImage(systemName: icono)
        c.imagePlacement = .top
        c.imagePadding = 6
        c.titleAlignment = .center
        c.cornerStyle = .fixed
        c.background.cornerRadius = 18
        c.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 6, bottom: 14, trailing: 6)
        c.attributedTitle = texto(valor, .cp(.title3, .bold))
        c.attributedSubtitle = texto(titulo, .cp(.footnote, .medium))
        var abierto = false
        return UIButton(configuration: c, primaryAction: UIAction { accion in
            guard let boton = accion.sender as? UIButton else { return }
            abierto.toggle()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            boton.configuration?.attributedSubtitle = texto(abierto ? detalle : titulo, .cp(.footnote, .medium))
        })
    }

    static func fila(_ vistas: [UIView]) -> UIStackView {
        let s = UIStackView(arrangedSubviews: vistas)
        s.spacing = 10
        s.distribution = .fillEqually
        return s
    }
}

// MARK: - Detalle de solicitudes
extension EstiloCP {
    static func vaciar(_ stack: UIStackView) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
    }

    static func filaInfo(_ icono: String, _ titulo: String, _ valor: String) -> UIStackView {
        let imagen = UIImageView(image: UIImage(systemName: icono))
        imagen.tintColor = .cpAzul
        imagen.contentMode = .scaleAspectFit
        imagen.widthAnchor.constraint(equalToConstant: 28).isActive = true
        let textos = UIStackView(arrangedSubviews: [etiqueta(titulo, .footnote), etiqueta(valor, .body, .semibold)])
        textos.axis = .vertical
        let fila = UIStackView(arrangedSubviews: [imagen, textos])
        fila.spacing = 12
        fila.alignment = .center
        return fila
    }

    /// Tarjeta de estado con barra de avance del servicio.
    static func estado(_ estado: EstadoSolicitud, mascota: String, servicio: String) -> UIStackView {
        let pasos: [EstadoSolicitud] = [.pendiente, .aceptado, .enCurso, .completado]
        let color: UIColor
        switch estado {
        case .pendiente, .rechazado, .cancelado: color = .cpDurazno
        case .aceptado, .enCurso: color = .cpCielo
        case .completado: color = .cpMenta
        }
        var vistas: [UIView] = [etiqueta(estado.tituloMostrar, .title2, .bold),
                                etiqueta("\(servicio) de \(mascota)", .subheadline)]
        if let actual = pasos.firstIndex(of: estado) {
            let barra = fila(pasos.indices.map { i in
                let tramo = UIView()
                tramo.backgroundColor = i <= actual ? .cpAzul : .cpTarjeta
                tramo.layer.cornerRadius = 4
                tramo.heightAnchor.constraint(equalToConstant: 8).isActive = true
                return tramo
            })
            barra.spacing = 6
            barra.isAccessibilityElement = true
            barra.accessibilityLabel = "Paso \(actual + 1) de \(pasos.count)"
            vistas.append(barra)
        }
        return tarjeta(vistas, color: color)
    }

    static func bitacora(_ stack: UIStackView, mensajes: [String], vacio: String) {
        vaciar(stack)
        if mensajes.isEmpty {
            stack.addArrangedSubview(etiqueta(vacio, .subheadline))
        }
        mensajes.forEach { stack.addArrangedSubview(tarjeta([etiqueta($0, .subheadline)], color: .cpCielo)) }
    }

    static func estilizar(_ config: inout UIButton.Configuration, color: UIColor) {
        let suave = [UIColor.cpCielo, .cpLila, .cpDurazno].contains(color)
        config.baseBackgroundColor = color
        config.baseForegroundColor = suave ? .cpTinta : .white
        config.cornerStyle = .capsule
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { atributos in
            var nuevos = atributos
            nuevos.font = UIFont.cp(.headline, .semibold)
            return nuevos
        }
    }
}
