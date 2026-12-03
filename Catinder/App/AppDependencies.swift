import Foundation

final class AppDependencies {
    let catService: any CatService
    let store: CatinderStore

    init(catService: any CatService, store: CatinderStore) {
        self.catService = catService
        self.store = store
    }

    static func live(configuration: LaunchConfiguration) -> AppDependencies {
        make(configuration: configuration, storage: .live)
    }

    // The reset must happen before the store is created: CatinderStore reads the file in its
    // initializer, so building it first would load the old favorites into memory and the first
    // screen (or the next save) would bring them back even though the file was erased. Erasing
    // first, then loading, means the first screen already sees an empty state. The service is
    // created exactly once here, so every screen shares one fixture and its per-filter cursors.
    // Summary: Erase before load guarantees a reset launch never shows or resurrects old favorites.
    static func make(configuration: LaunchConfiguration, storage: StateFileStorage) -> AppDependencies {
        if configuration.shouldReset {
            storage.erase()
        }
        let store = CatinderStore(storage: storage)
        return AppDependencies(catService: configuration.makeCatService(), store: store)
    }
}
