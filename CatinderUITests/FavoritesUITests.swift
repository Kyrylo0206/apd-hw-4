import XCTest

final class FavoritesUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testEmptyState() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self

        kit.tapButton("nav.favorites", in: app)
        XCTAssertTrue(kit.element("favorites.empty", in: app).waitForExistence(timeout: kit.timeout))
        XCTAssertEqual(kit.count(of: "favorites.empty", in: app), 1)
        let favoriteRows = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'favorite.'"))
        XCTAssertEqual(favoriteRows.count, 0)
    }

    @MainActor
    func testAddIdempotentOrderAndRemove() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self
        let name = kit.element("cat.name", in: app)

        // Save milo twice: the second tap on an already saved cat must be possible and a no-op.
        XCTAssertTrue(kit.waitForValue(name, "milo"))
        kit.tapButton("cat.favorite", in: app)
        kit.assertHittable(app.buttons["cat.favorite"])
        kit.tapButton("cat.favorite", in: app)

        kit.tapButton("cat.next", in: app)
        XCTAssertTrue(kit.waitForValue(name, "luna"))
        kit.tapButton("cat.favorite", in: app)

        kit.tapButton("nav.favorites", in: app)
        let milo = kit.element("favorite.milo", in: app)
        let luna = kit.element("favorite.luna", in: app)
        XCTAssertTrue(milo.waitForExistence(timeout: kit.timeout))
        XCTAssertTrue(luna.waitForExistence(timeout: kit.timeout))
        for identifier in ["favorite.milo", "favorite.luna", "favorite.remove.milo", "favorite.remove.luna"] {
            XCTAssertEqual(kit.count(of: identifier, in: app), 1, "\(identifier) must resolve to exactly one element")
        }
        XCTAssertEqual(milo.value as? String, "milo")
        XCTAssertEqual(luna.value as? String, "luna")
        XCTAssertLessThan(milo.frame.minY, luna.frame.minY, "earliest favorite must be on top")
        XCTAssertFalse(kit.element("favorites.empty", in: app).exists)

        kit.tapButton("favorite.remove.milo", in: app)
        XCTAssertTrue(kit.waitForNonexistence(milo))
        XCTAssertTrue(luna.exists)
        XCTAssertEqual(kit.count(of: "favorite.remove.milo", in: app), 0)

        // Back on discovery the displayed cat is still luna; cycle to milo and save it again.
        kit.tapButton("nav.discovery", in: app)
        XCTAssertTrue(kit.waitForValue(name, "luna"))
        for expected in ["leo", "milo"] {
            kit.tapButton("cat.next", in: app)
            XCTAssertTrue(kit.waitForValue(name, expected), "expected \(expected)")
        }
        kit.tapButton("cat.favorite", in: app)

        kit.tapButton("nav.favorites", in: app)
        XCTAssertTrue(milo.waitForExistence(timeout: kit.timeout))
        XCTAssertTrue(luna.exists)
        XCTAssertGreaterThan(milo.frame.minY, luna.frame.minY, "a re-added favorite is appended at the end")
    }

    @MainActor
    func testNavigationPreservesDiscoveryWithoutNewRequest() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self
        let name = kit.element("cat.name", in: app)

        XCTAssertTrue(kit.waitForValue(name, "milo"))
        kit.tapButton("cat.next", in: app)
        XCTAssertTrue(kit.waitForValue(name, "luna"))

        kit.tapButton("nav.favorites", in: app)
        XCTAssertTrue(kit.element("favorites.empty", in: app).waitForExistence(timeout: kit.timeout))
        kit.tapButton("nav.discovery", in: app)

        XCTAssertEqual(name.value as? String, "luna")
        XCTAssertFalse(kit.element("cat.loading", in: app).exists)
        // A new request would replace luna with leo after one second; it must not happen.
        XCTAssertTrue(kit.valueStaysUnchanged(name, "luna", for: 2.5))
        XCTAssertFalse(kit.element("cat.loading", in: app).exists)
    }
}
