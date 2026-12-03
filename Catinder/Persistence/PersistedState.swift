import Foundation

struct PersistedState: Codable, Equatable {
    var favorites: [Cat]
    var breedFilter: BreedFilter

    static let empty = PersistedState(favorites: [], breedFilter: .all)

    private enum CodingKeys: String, CodingKey {
        case favorites
        case breedFilter
    }

    init(favorites: [Cat], breedFilter: BreedFilter) {
        self.favorites = favorites
        self.breedFilter = breedFilter
    }

    // Decoding is deliberately tolerant: a missing favorites key becomes an empty list and the
    // filter is read as a plain String, so a value this build does not know (for example one
    // written by a newer version) falls back to .all instead of failing the whole decode.
    // Failing here would make load() return .empty and silently wipe the user's favorites.
    // Summary: An unknown or missing breed filter can never cost the user their saved favorites.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        favorites = try container.decodeIfPresent([Cat].self, forKey: .favorites) ?? []
        let rawFilter = try container.decodeIfPresent(String.self, forKey: .breedFilter)
        breedFilter = rawFilter.flatMap(BreedFilter.init(rawValue:)) ?? .all
    }
}
