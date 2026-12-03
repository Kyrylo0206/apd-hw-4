import XCTest
@testable import Catinder

final class CatinderStoreTests: XCTestCase {
    @MainActor func testAddIsIdempotent() async throws {
        let store = CatinderStore(storage: TestSupport.makeTempStorage(for: self))
        XCTAssertTrue(store.addFavorite(TestCats.milo))
        XCTAssertFalse(store.addFavorite(TestCats.milo))
        XCTAssertEqual(store.favorites, [TestCats.milo])
        XCTAssertTrue(store.isFavorite(id: "milo"))
        XCTAssertFalse(store.isFavorite(id: "luna"))
    }

    @MainActor func testInsertionOrderPreserved() async throws {
        let store = CatinderStore(storage: TestSupport.makeTempStorage(for: self))
        store.addFavorite(TestCats.milo)
        store.addFavorite(TestCats.luna)
        store.addFavorite(TestCats.leo)
        XCTAssertEqual(store.favorites.map(\.id), ["milo", "luna", "leo"])
    }

    @MainActor func testRemoveThenReAddAppendsAtEnd() async throws {
        let store = CatinderStore(storage: TestSupport.makeTempStorage(for: self))
        store.addFavorite(TestCats.milo)
        store.addFavorite(TestCats.luna)
        store.removeFavorite(id: "milo")
        XCTAssertEqual(store.favorites.map(\.id), ["luna"])
        store.addFavorite(TestCats.milo)
        XCTAssertEqual(store.favorites.map(\.id), ["luna", "milo"])
    }

    @MainActor func testMutationsPersistAcrossInstances() async throws {
        let storage = TestSupport.makeTempStorage(for: self)
        let first = CatinderStore(storage: storage)
        first.addFavorite(TestCats.milo)
        first.addFavorite(TestCats.luna)
        XCTAssertEqual(CatinderStore(storage: storage).favorites.map(\.id), ["milo", "luna"])

        first.removeFavorite(id: "milo")
        let reloaded = CatinderStore(storage: storage)
        XCTAssertEqual(reloaded.favorites, [TestCats.luna])
    }

    @MainActor func testBreedFilterPersists() async throws {
        let storage = TestSupport.makeTempStorage(for: self)
        let first = CatinderStore(storage: storage)
        XCTAssertEqual(first.breedFilter, .all)
        first.setBreedFilter(.tabby)
        first.addFavorite(TestCats.milo)

        let reloaded = CatinderStore(storage: storage)
        XCTAssertEqual(reloaded.breedFilter, .tabby)
        XCTAssertEqual(reloaded.favorites, [TestCats.milo])
    }
}
