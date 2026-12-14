import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }

        let window = UIWindow(windowScene: windowScene)
        self.window = window
        TemaManager.shared.restaurar(en: window)
        evaluarRutaInicial()
        window.makeKeyAndVisible()
    }

    func evaluarRutaInicial() {
        if let sesion = CoreDataStack.shared.obtenerSesionActual() {
            mostrarContenedorPrincipal(usuario: sesion.usuario, vistaActiva: sesion.vistaActiva)
        } else {
            mostrarLogin()
        }
    }

    func mostrarLogin() {
        let loginVC = LoginViewController()
        loginVC.alAutenticarExitosamente = { [weak self] in
            self?.evaluarRutaInicial()
        }
        cambiarRootViewController(loginVC)
    }

    func mostrarContenedorPrincipal(usuario: Usuario, vistaActiva: RolUsuario) {
        let contenedor = MainPageContainerViewController(usuario: usuario, vistaActiva: vistaActiva)
        let nav = UINavigationController(rootViewController: contenedor)
        cambiarRootViewController(nav)
    }

    private func cambiarRootViewController(_ vc: UIViewController) {
        guard let window = window else { return }
        window.rootViewController = vc
        UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve, animations: nil)
    }
}
