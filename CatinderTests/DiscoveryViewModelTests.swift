import XCTest
@testable import Catinder

final class DiscoveryViewModelTests: XCTestCase {
    private struct Harness {
        let model: DiscoveryViewModel
        let service: ControlledCatService
        let store: CatinderStore
        let storage: StateFileStorage
    }

    @MainActor private func makeHarness(filter: BreedFilter = .all) -> Harness {
        let storage = TestSupport.makeTempStorage(for: self)
        let store = CatinderStore(storage: storage)
        store.setBreedFilter(filter)
        let service = ControlledCatService()
        let model = DiscoveryViewModel(service: service, store: store)
        return Harness(model: model, service: service, store: store, storage: storage)
    }

    @MainActor func testStartEntersLoadingThenLoaded() async throws {
        let harness = makeHarness()
        var observedStates: [DiscoveryState] = []
        harness.model.onChange = { observedStates.append(harness.model.state) }
        XCTAssertEqual(harness.model.state, .idle)

        harness.model.start()
        XCTAssertEqual(harness.model.state, .loading)
        XCTAssertTrue(harness.model.isRequestInFlight)
        await TestSupport.waitUntil { harness.service.requests.count == 1 }

        harness.service.succeed(with: TestCats.milo)
        await harness.model.waitForPendingRequests()

        XCTAssertEqual(harness.model.state, .loaded(TestCats.milo))
        XCTAssertEqual(harness.model.currentCat, TestCats.milo)
        XCTAssertFalse(harness.model.isRequestInFlight)
        XCTAssertEqual(observedStates, [.loading, .loaded(TestCats.milo)])
        XCTAssertEqual(harness.service.requests, [nil])
    }

    @MainActor func testFailureThenRetryUsesSameService() async throws {
        let harness = makeHarness()
        harness.model.start()
        await TestSupport.waitUntil { harness.service.requests.count == 1 }
        harness.service.fail()
        await harness.model.waitForPendingRequests()
        XCTAssertEqual(harness.model.state, .failed)
        XCTAssertNil(harness.model.currentCat)

        harness.model.retry()
        XCTAssertEqual(harness.model.state, .loading)
        await TestSupport.waitUntil { harness.service.requests.count == 2 }
        harness.service.succeed(with: TestCats.milo)
        await harness.model.waitForPendingRequests()

        XCTAssertEqual(harness.model.state, .loaded(TestCats.milo))
        XCTAssertEqual(harness.service.requests, [nil, nil])
    }

    @MainActor func testSingleInFlightIgnoresNextWhileLoading() async throws {
        let harness = makeHarness()
        harness.model.start()
        await TestSupport.waitUntil { harness.service.requests.count == 1 }

        harness.model.next()
        harness.model.next()
        harness.model.retry()
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(harness.service.requests.count, 1)
        XCTAssertEqual(harness.service.pendingCount, 1)

        harness.service.succeed(with: TestCats.milo)
        await harness.model.waitForPendingRequests()
        harness.model.next()
        await TestSupport.waitUntil { harness.service.requests.count == 2 }
        harness.service.succeed(with: TestCats.luna)
        await harness.model.waitForPendingRequests()
        XCTAssertEqual(harness.model.state, .loaded(TestCats.luna))
    }

    @MainActor func testFilterChangeMidRequestDiscardsStaleResultAndRequestsNewFilter() async throws {
        let harness = makeHarness()
        harness.model.start()
        await TestSupport.waitUntil { harness.service.requests.count == 1 }

        harness.model.select(.tabby)
        XCTAssertEqual(harness.model.filter, .tabby)
        XCTAssertEqual(harness.model.state, .loading)
        XCTAssertEqual(harness.service.requests.count, 1, "no second request while one is in flight")

        // The answer to the first (unfiltered) request arrives after the filter changed.
        harness.service.succeed(with: TestCats.luna)
        await TestSupport.waitUntil { harness.service.requests.count == 2 }
        XCTAssertEqual(harness.service.requests, [nil, "tabby"])
        XCTAssertEqual(harness.model.state, .loading, "the stale cat must not be shown")

        harness.service.succeed(with: TestCats.milo)
        await harness.model.waitForPendingRequests()
        XCTAssertEqual(harness.model.state, .loaded(TestCats.milo))
        XCTAssertEqual(harness.service.requests.count, 2)
    }

    @MainActor func testSelectPersistsFilterImmediately() async throws {
        let harness = makeHarness()
        harness.model.select(.siamese)
        XCTAssertEqual(harness.store.breedFilter, .siamese)
        XCTAssertEqual(CatinderStore(storage: harness.storage).breedFilter, .siamese)

        await TestSupport.waitUntil { harness.service.requests.count == 1 }
        XCTAssertEqual(harness.service.requests, ["siamese"])
        harness.service.succeed(with: TestCats.luna)
        await harness.model.waitForPendingRequests()
        XCTAssertEqual(harness.model.state, .loaded(TestCats.luna))
    }

    @MainActor func testFavoriteIsIdempotentAndNoOpWhenNotLoaded() async throws {
        let harness = makeHarness()
        harness.model.favoriteCurrentCat()
        XCTAssertEqual(harness.store.favorites, [])

        harness.model.start()
        harness.model.favoriteCurrentCat()
        XCTAssertEqual(harness.store.favorites, [], "loading state must not favorite anything")
        await TestSupport.waitUntil { harness.service.requests.count == 1 }
        harness.service.succeed(with: TestCats.milo)
        await harness.model.waitForPendingRequests()

        XCTAssertFalse(harness.model.isCurrentCatFavorite)
        harness.model.favoriteCurrentCat()
        harness.model.favoriteCurrentCat()
        XCTAssertEqual(harness.store.favorites, [TestCats.milo])
        XCTAssertTrue(harness.model.isCurrentCatFavorite)
    }

    @MainActor func testInitialFilterComesFromStore() async throws {
        let harness = makeHarness(filter: .siamese)
        XCTAssertEqual(harness.model.filter, .siamese)

        harness.model.start()
        await TestSupport.waitUntil { harness.service.requests.count == 1 }
        XCTAssertEqual(harness.service.requests, ["siamese"])
        harness.service.succeed(with: TestCats.luna)
        await harness.model.waitForPendingRequests()
    }
}
