import Foundation

enum DiscoveryState: Equatable {
    case idle
    case loading
    case loaded(Cat)
    case failed
}

final class DiscoveryViewModel {
    private(set) var state: DiscoveryState = .idle {
        didSet { onChange?() }
    }
    private(set) var filter: BreedFilter
    var onChange: (() -> Void)?

    private let service: any CatService
    private let store: CatinderStore
    private var inFlightRequest: Task<Void, Never>?

    init(service: any CatService, store: CatinderStore) {
        self.service = service
        self.store = store
        self.filter = store.breedFilter
    }

    var currentCat: Cat? {
        if case .loaded(let cat) = state { return cat }
        return nil
    }

    var isCurrentCatFavorite: Bool {
        guard let cat = currentCat else { return false }
        return store.isFavorite(id: cat.id)
    }

    var isRequestInFlight: Bool { inFlightRequest != nil }

    func start() {
        guard state == .idle else { return }
        requestCat()
    }

    func next() {
        requestCat()
    }

    func retry() {
        requestCat()
    }

    // Each filter has its own cursor inside the fixture service, keyed by breedID ?? "all", so
    // switching filters never rewinds another filter's sequence; a new service (a relaunch)
    // starts every filter at its first cat. Every tap on a breed button requests a cat, so
    // choosing tabby right after the first cat shows the first tabby, then leo, then milo again.
    // The filter and its persisted copy change immediately, before the response arrives.
    // Summary: Selecting a filter updates and saves it at once, then requests a cat for that filter.
    func select(_ newFilter: BreedFilter) {
        filter = newFilter
        store.setBreedFilter(newFilter)
        onChange?()
        requestCat()
    }

    func favoriteCurrentCat() {
        guard let cat = currentCat else { return }
        store.addFavorite(cat)
        onChange?()
    }

    func waitForPendingRequests() async {
        while let task = inFlightRequest {
            await task.value
        }
    }

    // At most one request may be in flight, so a second call while one is pending is ignored
    // instead of queued. The Task inherits the main actor, so the UI stays responsive while the
    // fixture sleeps (the await suspends, it does not block), and the result is delivered on the
    // main actor without any extra hopping. The service is captured by value, not through self.
    // Summary: A single in-flight guard serialises requests while the main thread is never blocked.
    private func requestCat() {
        guard inFlightRequest == nil else { return }
        let requestedFilter = filter
        let service = self.service
        state = .loading
        inFlightRequest = Task { [weak self] in
            let outcome: Result<Cat, Error>
            do {
                outcome = .success(try await service.nextCat(breedID: requestedFilter.breedID))
            } catch {
                outcome = .failure(error)
            }
            self?.finishRequest(outcome, requestedFilter: requestedFilter)
        }
    }

    // The filter can change while a request is pending. That result belongs to the old filter, so
    // it is dropped (including a failure) and exactly one new request is issued for the current
    // filter; the request is not cancelled because the fixture cursor has already advanced
    // for it and cancelling would not make the service forget that. Clearing inFlightRequest
    // first is what allows requestCat to start the replacement.
    // Summary: A response for a filter that is no longer active is discarded and re-requested.
    private func finishRequest(_ outcome: Result<Cat, Error>, requestedFilter: BreedFilter) {
        inFlightRequest = nil
        guard requestedFilter == filter else {
            requestCat()
            return
        }
        switch outcome {
        case .success(let cat):
            state = .loaded(cat)
        case .failure:
            state = .failed
        }
    }
}
