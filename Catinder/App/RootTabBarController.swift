import UIKit

final class RootTabBarController: UITabBarController {
    init(dependencies: AppDependencies) {
        super.init(nibName: nil, bundle: nil)

        let discoveryModel = DiscoveryViewModel(service: dependencies.catService, store: dependencies.store)
        let discovery = DiscoveryViewController(viewModel: discoveryModel)
        discovery.title = "Discover"
        let discoveryNav = UINavigationController(rootViewController: discovery)
        discoveryNav.tabBarItem = UITabBarItem(title: "Discover", image: UIImage(systemName: "cat.fill"), tag: 0)
        discoveryNav.tabBarItem.accessibilityIdentifier = AccessibilityID.navDiscovery

        let favorites = FavoritesViewController(store: dependencies.store)
        favorites.title = "Favorites"
        let favoritesNav = UINavigationController(rootViewController: favorites)
        favoritesNav.tabBarItem = UITabBarItem(title: "Favorites", image: UIImage(systemName: "heart.fill"), tag: 1)
        favoritesNav.tabBarItem.accessibilityIdentifier = AccessibilityID.navFavorites

        viewControllers = [discoveryNav, favoritesNav]
        selectedIndex = 0
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }
}
