import XCTest
@testable import Catinder

final class StateFileStorageTests: XCTestCase {
    @MainActor func testLoadMissingFileReturnsEmpty() async throws {
        let storage = TestSupport.makeTempStorage(for: self)
        XCTAssertEqual(storage.load(), .empty)
    }

    @MainActor func testRoundTripPreservesOrderFullCatDataAndFilter() async throws {
        let storage = TestSupport.makeTempStorage(for: self)
        let state = PersistedState(favorites: [TestCats.luna, TestCats.milo, TestCats.leo], breedFilter: .siamese)
        try storage.save(state)

        let loaded = storage.load()
        XCTAssertEqual(loaded, state)
        XCTAssertEqual(loaded.favorites.map(\.id), ["luna", "milo", "leo"])
        XCTAssertEqual(loaded.favorites.first?.breedName, "Siamese")
        XCTAssertEqual(loaded.favorites.first?.imageName, "cat.fill")
        XCTAssertEqual(loaded.breedFilter, .siamese)
    }

    @MainActor func testCorruptFileReturnsEmptyWithoutCrash() async throws {
        let storage = TestSupport.makeTempStorage(for: self)
        try FileManager.default.createDirectory(
            at: storage.fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("this is { not json".utf8).write(to: storage.fileURL)
        XCTAssertEqual(storage.load(), .empty)
    }

    @MainActor func testUnknownFilterFallsBackToAllButKeepsFavorites() async throws {
        let storage = TestSupport.makeTempStorage(for: self)
        try FileManager.default.createDirectory(
            at: storage.fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let json = """
        {"breedFilter":"persian","favorites":[{"breedID":"tabby","breedName":"Tabby","id":"milo","imageName":"cat.fill"}]}
        """
        try Data(json.utf8).write(to: storage.fileURL)

        let loaded = storage.load()
        XCTAssertEqual(loaded.favorites, [TestCats.milo])
        XCTAssertEqual(loaded.breedFilter, .all)
    }

    @MainActor func testEraseRemovesFile() async throws {
        let storage = TestSupport.makeTempStorage(for: self)
        try storage.save(PersistedState(favorites: [TestCats.milo], breedFilter: .tabby))
        XCTAssertTrue(FileManager.default.fileExists(atPath: storage.fileURL.path))

        storage.erase()
        XCTAssertFalse(FileManager.default.fileExists(atPath: storage.fileURL.path))
        XCTAssertEqual(storage.load(), .empty)

        storage.erase()
    }
}
