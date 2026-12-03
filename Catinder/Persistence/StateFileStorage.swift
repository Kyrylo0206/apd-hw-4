import Foundation
import os

struct StateFileStorage {
    let fileURL: URL

    private static let logger = Logger(subsystem: "Catinder", category: "persistence")

    static var live: StateFileStorage {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let url = base
            .appendingPathComponent("Catinder", isDirectory: true)
            .appendingPathComponent("state.json", isDirectory: false)
        return StateFileStorage(fileURL: url)
    }

    func load() -> PersistedState {
        guard let data = try? Data(contentsOf: fileURL) else { return .empty }
        guard let state = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            Self.logger.error("state file is unreadable, starting from an empty state")
            return .empty
        }
        return state
    }

    // State lives in one JSON file written with .atomic, synchronously, on every mutation, instead
    // of UserDefaults. XCUIApplication.terminate() kills the process without any shutdown hook, and
    // UserDefaults flushes lazily, so only a write that has already finished is guaranteed to
    // survive. Atomic means a kill mid-write leaves the previous file intact, never a torn one.
    // Summary: Every mutation is on disk before the call returns, so a process kill cannot lose it.
    func save(_ state: PersistedState) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(state)
        try data.write(to: fileURL, options: .atomic)
    }

    func erase() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            try FileManager.default.removeItem(at: fileURL)
        } catch {
            Self.logger.error("could not erase state file: \(error.localizedDescription)")
        }
    }
}
