import XCTest
@testable import Catinder

// A real service answers on its own schedule, which makes "a request is in flight" impossible to
// hold still in a test. This double records every request and parks it on a continuation that the
// test resumes explicitly with succeed(with:) or fail(), oldest first. The test therefore decides
// when a response arrives and can assert on the state while the request is still pending.
// Summary: Continuations let a unit test freeze a request in flight and release it on demand.
@MainActor
final class ControlledCatService: CatService {
    private(set) var requests: [String?] = []
    private var pending: [CheckedContinuation<Cat, Error>] = []

    var pendingCount: Int { pending.count }

    func nextCat(breedID: String?) async throws -> Cat {
        requests.append(breedID)
        return try await withCheckedThrowingContinuation { continuation in
            pending.append(continuation)
        }
    }

    func succeed(with cat: Cat, file: StaticString = #filePath, line: UInt = #line) {
        guard !pending.isEmpty else {
            XCTFail("No pending request to complete", file: file, line: line)
            return
        }
        pending.removeFirst().resume(returning: cat)
    }

    func fail(file: StaticString = #filePath, line: UInt = #line) {
        guard !pending.isEmpty else {
            XCTFail("No pending request to fail", file: file, line: line)
            return
        }
        pending.removeFirst().resume(throwing: FixtureFailure.unavailable)
    }
}

@MainActor
enum TestCats {
    static let milo = Cat(id: "milo", breedID: "tabby", breedName: "Tabby", imageName: "cat.fill")
    static let luna = Cat(id: "luna", breedID: "siamese", breedName: "Siamese", imageName: "cat.fill")
    static let leo = Cat(id: "leo", breedID: "tabby", breedName: "Tabby", imageName: "cat.fill")
}

@MainActor
enum TestSupport {
    static func makeTempStorage(for test: XCTestCase) -> StateFileStorage {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CatinderTests-\(UUID().uuidString)", isDirectory: true)
        test.addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return StateFileStorage(
            fileURL: directory
                .appendingPathComponent("nested", isDirectory: true)
                .appendingPathComponent("state.json", isDirectory: false)
        )
    }

    static func waitUntil(
        timeout: TimeInterval = 2,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ condition: () -> Bool
    ) async {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() {
            if Date() > deadline {
                XCTFail("Timed out waiting for condition", file: file, line: line)
                return
            }
            try? await Task.sleep(for: .milliseconds(5))
        }
    }
}
