import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    // The dependencies are borrowed from the app delegate instead of being built here. A scene can
    // be disconnected and connected again during one process, and creating them per scene would
    // rerun the launch reset and start a fresh fixture, losing the cursor and the loaded cat.
    // Summary: The scene only installs the UI; the app delegate owns the long-lived dependencies.
    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        guard let appDelegate = UIApplication.shared.delegate as? CatinderApp else {
            preconditionFailure("CatinderApp must be the application delegate")
        }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = RootTabBarController(dependencies: appDelegate.dependencies)
        window.makeKeyAndVisible()
        self.window = window
    }
}
