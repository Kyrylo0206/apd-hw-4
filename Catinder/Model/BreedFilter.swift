import Foundation

enum BreedFilter: String, Codable, CaseIterable {
    case all
    case tabby
    case siamese

    var breedID: String? {
        switch self {
        case .all: return nil
        case .tabby: return "tabby"
        case .siamese: return "siamese"
        }
    }

    var title: String {
        switch self {
        case .all: return "All"
        case .tabby: return "Tabby"
        case .siamese: return "Siamese"
        }
    }
}
