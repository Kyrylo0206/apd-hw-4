import XCTest
@testable import Catinder

final class AppDependenciesTests: XCTestCase {
    @MainActor private func seed(_ storage: StateFileStorage) {
        let store = CatinderStore(storage: storage)
        store.addFavorite(TestCats.milo)
        store.addFavorite(TestCats.luna)
        store.setBreedFilter(.siamese)
    }

    @MainActor func testResetErasesFavoritesAndRestoresAllFilter() async throws {
        let storage = TestSupport.makeTempStorage(for: self)
        seed(storage)

        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "success", "CATINDER_RESET": "1"])
        let dependencies = AppDependencies.make(configuration: configuration, storage: storage)

        XCTAssertEqual(dependencies.store.favorites, [])
        XCTAssertEqual(dependencies.store.breedFilter, .all)
        // Nothing may come back from disk either: the file was erased before the store loaded.
        let reloaded = CatinderStore(storage: storage)
        XCTAssertEqual(reloaded.favorites, [])
        XCTAssertEqual(reloaded.breedFilter, .all)
    }

    @MainActor func testNoResetRetainsState() async throws {
        let storage = TestSupport.makeTempStorage(for: self)
        seed(storage)

        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "success"])
        let dependencies = AppDependencies.make(configuration: configuration, storage: storage)

        XCTAssertEqual(dependencies.store.favorites.map(\.id), ["milo", "luna"])
        XCTAssertEqual(dependencies.store.breedFilter, .siamese)
    }
}
