import Foundation
import os

final class CatinderStore {
    private(set) var favorites: [Cat]
    private(set) var breedFilter: BreedFilter

    private let storage: StateFileStorage
    private let logger = Logger(subsystem: "Catinder", category: "store")

    init(storage: StateFileStorage) {
        self.storage = storage
        let state = storage.load()
        favorites = state.favorites
        breedFilter = state.breedFilter
    }

    func isFavorite(id: String) -> Bool {
        favorites.contains { $0.id == id }
    }

    // A favorite is identified by its cat id, so saving a cat that is already stored is a no-op
    // (it returns false and does not touch the file). New cats are appended, never inserted, so
    // the array order is the insertion order the favorites screen must show, and a removed cat
    // that is saved again lands at the end. The change is written to disk immediately.
    // Summary: Saving is idempotent per id, keeps insertion order, and persists before returning.
    @discardableResult
    func addFavorite(_ cat: Cat) -> Bool {
        guard !isFavorite(id: cat.id) else { return false }
        favorites.append(cat)
        persist()
        return true
    }

    func removeFavorite(id: String) {
        guard isFavorite(id: id) else { return }
        favorites.removeAll { $0.id == id }
        persist()
    }

    func setBreedFilter(_ filter: BreedFilter) {
        guard filter != breedFilter else { return }
        breedFilter = filter
        persist()
    }

    private func persist() {
        do {
            try storage.save(PersistedState(favorites: favorites, breedFilter: breedFilter))
        } catch {
            logger.error("could not persist state: \(error.localizedDescription)")
        }
    }
}
