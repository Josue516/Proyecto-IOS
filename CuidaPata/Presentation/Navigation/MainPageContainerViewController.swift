import UIKit
import FirebaseAuth

final class MainPageContainerViewController: UIViewController {

    private let usuario: Usuario
    private let vistaActiva: RolUsuario
    private let pageTitles: [String]
    private let pages: [UIViewController]
    private var currentIndex = 0

    // Barra superior sincronizada con UISegmentedControl
    private lazy var segmentedControl: UISegmentedControl = {
        let control = UISegmentedControl(items: pageTitles)
        control.selectedSegmentIndex = 0
        control.selectedSegmentTintColor = .cuidaPataVerde
        control.setTitleTextAttributes([.foregroundColor: UIColor.white, .font: UIFont.cp(.footnote, .semibold)], for: .selected)
        control.setTitleTextAttributes([.foregroundColor: UIColor.cpTinta, .font: UIFont.cp(.footnote, .medium)], for: .normal)
        control.translatesAutoresizingMaskIntoConstraints = false
        control.addTarget(self, action: #selector(segmentChanged(_:)), for: .valueChanged)
        return control
    }()

    // UIPageViewController con .scroll para máximo rendimiento en CPU
    private lazy var pageViewController: UIPageViewController = {
        let pvc = UIPageViewController(
            transitionStyle: .scroll,
            navigationOrientation: .horizontal,
            options: [.interPageSpacing: 8]
        )
        pvc.dataSource = self
        pvc.delegate = self
        pvc.view.translatesAutoresizingMaskIntoConstraints = false
        return pvc
    }()

    // MARK: - Inicializador por Rol

    init(usuario: Usuario, vistaActiva: RolUsuario) {
        self.usuario = usuario
        self.vistaActiva = vistaActiva
        if vistaActiva == .cuidador {
            self.pageTitles = ["Solicitudes", "Servicios", "Perfil"]
            self.pages = [
                SolicitudesCuidadorViewController(),
                MisServiciosCuidadorViewController(),
                PerfilCuidadorViewController()
            ]
        } else {
            self.pageTitles = ["Buscar", "Mascotas", "Servicios", "Perfil"]
            self.pages = [
                ExplorarCuidadoresViewController(),
                MisMascotasViewController(),
                MisSolicitudesViewController(),
                PerfilDuenoViewController()
            ]
        }
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Ciclo de Vida

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "CuidaPata • \(vistaActiva.tituloMostrar)"
        view.backgroundColor = .cpFondo
        configurarBarraNavegacion()
        setupHierarchy()
        setupConstraints()
        if let firstPage = pages.first {
            pageViewController.setViewControllers([firstPage], direction: .forward, animated: false)
        }
    }

    private func configurarBarraNavegacion() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .cpFondo
        appearance.titleTextAttributes = [.foregroundColor: UIColor.cpTinta, .font: UIFont.cp(.headline, .bold)]
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.tintColor = .cuidaPataVerde

        // Botón tema (luna/sol) — sin texto, ocupa mínimo espacio
        let iconoTema = TemaManager.shared.esModoOscuro ? "sun.max.fill" : "moon.fill"
        let botonTema = UIBarButtonItem(
            image: UIImage(systemName: iconoTema),
            style: .plain,
            target: self,
            action: #selector(alternarTema)
        )
        botonTema.tintColor = .cpAzul

        // Botón Cerrar Sesión a la derecha
        let botonSalir = UIBarButtonItem(
            title: "Salir",
            style: .plain,
            target: self,
            action: #selector(confirmarCerrarSesion)
        )
        botonSalir.tintColor = .systemRed

        navigationItem.rightBarButtonItems = [botonSalir, botonTema]

        // Botón cambio de rol a la izquierda (exclusivo para administradores)
        if usuario.rol == .admin {
            let tituloAdmin = (vistaActiva == .dueno) ? "Modo Cuidador" : "Modo Dueño"
            navigationItem.leftBarButtonItem = UIBarButtonItem(
                title: tituloAdmin,
                style: .done,
                target: self,
                action: #selector(alternarVistaAdmin)
            )
        }
    }

    private func setupHierarchy() {
        view.addSubview(segmentedControl)
        addChild(pageViewController)
        view.addSubview(pageViewController.view)
        pageViewController.didMove(toParent: self)
    }

    private func setupConstraints() {
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            segmentedControl.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: 8),
            segmentedControl.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 16),
            segmentedControl.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -16),
            segmentedControl.heightAnchor.constraint(equalToConstant: 36),
            pageViewController.view.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: 8),
            pageViewController.view.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            pageViewController.view.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            pageViewController.view.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor)
        ])
    }

    // MARK: - Acciones

    @objc private func alternarTema() {
        let nuevoEstilo = TemaManager.shared.alternar(en: view.window)
        let nuevoIcono = nuevoEstilo == .dark ? "sun.max.fill" : "moon.fill"
        // Actualizar el ícono del botón sin reconstruir toda la barra
        navigationItem.rightBarButtonItems?.first(where: { $0.action == #selector(alternarTema) })?
            .image = UIImage(systemName: nuevoIcono)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    @objc private func segmentChanged(_ sender: UISegmentedControl) {
        let targetIndex = sender.selectedSegmentIndex
        guard targetIndex != currentIndex, pages.indices.contains(targetIndex) else { return }
        let direction: UIPageViewController.NavigationDirection = targetIndex > currentIndex ? .forward : .reverse
        currentIndex = targetIndex
        pageViewController.setViewControllers([pages[targetIndex]], direction: direction, animated: true)
    }

    @objc private func alternarVistaAdmin() {
        guard usuario.rol == .admin else { return }
        let nuevaVista: RolUsuario = (vistaActiva == .dueno) ? .cuidador : .dueno
        CoreDataStack.shared.actualizarVistaActiva(nuevaVista)
        if let sceneDelegate = view.window?.windowScene?.delegate as? SceneDelegate {
            sceneDelegate.evaluarRutaInicial()
        }
    }

    @objc private func confirmarCerrarSesion() {
        let alerta = UIAlertController(title: "Cerrar Sesión", message: "¿Deseas salir de tu cuenta actual?", preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Salir", style: .destructive) { [weak self] _ in
            self?.ejecutarLogout()
        })
        present(alerta, animated: true)
    }

    private func ejecutarLogout() {
        try? Auth.auth().signOut()
        CoreDataStack.shared.cerrarSesion()
        (view.window?.windowScene?.delegate as? SceneDelegate)?.mostrarLogin()
    }
}

// MARK: - UIPageViewControllerDataSource & Delegate

extension MainPageContainerViewController: UIPageViewControllerDataSource, UIPageViewControllerDelegate {
    func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerBefore viewController: UIViewController
    ) -> UIViewController? {
        guard let index = pages.firstIndex(of: viewController), index > 0 else { return nil }
        return pages[index - 1]
    }

    func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerAfter viewController: UIViewController
    ) -> UIViewController? {
        guard let index = pages.firstIndex(of: viewController), index < pages.count - 1 else { return nil }
        return pages[index + 1]
    }

    func pageViewController(
        _ pageViewController: UIPageViewController,
        didFinishAnimating finished: Bool,
        previousViewControllers: [UIViewController],
        transitionCompleted completed: Bool
    ) {
        guard completed,
              let visibleVC = pageViewController.viewControllers?.first,
              let index = pages.firstIndex(of: visibleVC) else { return }
        currentIndex = index
        segmentedControl.selectedSegmentIndex = index
    }
}
