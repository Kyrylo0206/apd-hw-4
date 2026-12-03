import XCTest
@testable import Catinder

final class DiscoveryFixtureIntegrationTests: XCTestCase {
    @MainActor func testFailFirstThenRetryReturnsMilo() async throws {
        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "fail-first"])
        let store = CatinderStore(storage: TestSupport.makeTempStorage(for: self))
        let model = DiscoveryViewModel(service: configuration.makeCatService(), store: store)

        model.start()
        await model.waitForPendingRequests()
        XCTAssertEqual(model.state, .failed)

        model.retry()
        await model.waitForPendingRequests()
        XCTAssertEqual(model.currentCat?.id, "milo")
    }

    @MainActor func testNextCyclesLunaLeoMilo() async throws {
        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "success"])
        let store = CatinderStore(storage: TestSupport.makeTempStorage(for: self))
        let model = DiscoveryViewModel(service: configuration.makeCatService(), store: store)

        model.start()
        await model.waitForPendingRequests()
        var ids = [model.currentCat?.id]
        for _ in 0..<3 {
            model.next()
            await model.waitForPendingRequests()
            ids.append(model.currentCat?.id)
        }
        XCTAssertEqual(ids, ["milo", "luna", "leo", "milo"])
    }

    @MainActor func testFilteredCursorsAreIndependent() async throws {
        let service = FixtureCatService()
        let tabbyFirst = try await service.nextCat(breedID: "tabby")
        let tabbySecond = try await service.nextCat(breedID: "tabby")
        let siamese = try await service.nextCat(breedID: "siamese")
        let all = try await service.nextCat(breedID: nil)
        XCTAssertEqual([tabbyFirst.id, tabbySecond.id], ["milo", "leo"])
        XCTAssertEqual(siamese.id, "luna")
        XCTAssertEqual(all.id, "milo")
    }
}
