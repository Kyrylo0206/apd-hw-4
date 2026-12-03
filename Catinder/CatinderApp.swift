import UIKit

@main
final class CatinderApp: UIResponder, UIApplicationDelegate {
    // UIKit creates the app delegate before any scene connects, so building the dependencies as a
    // stored property runs the launch-time reset before the first screen exists. The delegate lives
    // for the whole process, which also makes this the one place that owns the single cat service;
    // scenes only borrow it, so a second scene or a screen rebuild can never reset the fixture.
    // Summary: The composition root is created once per process, before the first screen is shown.
    let dependencies = AppDependencies.live(
        configuration: LaunchConfiguration(environment: ProcessInfo.processInfo.environment)
    )

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}
