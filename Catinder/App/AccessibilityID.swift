import Foundation

enum AccessibilityID {
    static let catLoading = "cat.loading"
    static let catImage = "cat.image"
    static let catName = "cat.name"
    static let catError = "cat.error"
    static let catRetry = "cat.retry"
    static let catNext = "cat.next"
    static let catFavorite = "cat.favorite"
    static let navDiscovery = "nav.discovery"
    static let navFavorites = "nav.favorites"
    static let favoritesEmpty = "favorites.empty"
    static let breedSelection = "breed.selection"
    static let loadingShield = "cat.loadingShield"

    static func favorite(_ id: String) -> String { "favorite.\(id)" }
    static func favoriteRemove(_ id: String) -> String { "favorite.remove.\(id)" }
    static func breed(_ filter: BreedFilter) -> String { "breed.\(filter.rawValue)" }
}
