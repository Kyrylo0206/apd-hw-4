import XCTest

final class DiscoveryUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSuccessShowsMiloAndEnablesActions() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self

        XCTAssertTrue(kit.waitForValue(kit.element("cat.name", in: app), "milo"))
        XCTAssertTrue(kit.element("cat.image", in: app).exists)
        XCTAssertTrue(kit.waitForNonexistence(kit.element("cat.loading", in: app)))
        kit.assertHittable(app.buttons["cat.next"])
        kit.assertHittable(app.buttons["cat.favorite"])
        kit.assertHittable(app.buttons["nav.favorites"])
    }

    @MainActor
    func testLoadingScenarioBlocksActionsButKeepsNavigation() throws {
        // The loading scenario holds the request for 30 s; this test never waits for it.
        let app = CatinderUITestKit.launch(scenario: "loading", reset: true)
        let kit = CatinderUITestKit.self

        XCTAssertTrue(kit.element("cat.loading", in: app).waitForExistence(timeout: kit.timeout))
        XCTAssertFalse(kit.element("cat.name", in: app).exists)
        XCTAssertFalse(kit.element("cat.image", in: app).exists)
        kit.assertNotHittable(app.buttons["cat.next"])
        kit.assertNotHittable(app.buttons["cat.favorite"])
        kit.assertHittable(app.buttons["nav.favorites"])
        kit.assertHittable(app.buttons["nav.discovery"])

        kit.tapButton("nav.favorites", in: app)
        XCTAssertTrue(kit.element("favorites.empty", in: app).waitForExistence(timeout: kit.timeout))
        kit.tapButton("nav.discovery", in: app)
        XCTAssertTrue(kit.element("cat.loading", in: app).waitForExistence(timeout: kit.timeout))
        kit.assertNotHittable(app.buttons["cat.next"])
    }

    @MainActor
    func testFailFirstShowsErrorThenRetryReturnsMilo() throws {
        let app = CatinderUITestKit.launch(scenario: "fail-first", reset: true)
        let kit = CatinderUITestKit.self

        XCTAssertTrue(kit.element("cat.error", in: app).waitForExistence(timeout: kit.timeout))
        XCTAssertFalse(kit.element("cat.name", in: app).exists)
        kit.assertHittable(app.buttons["cat.retry"])

        kit.tapButton("cat.retry", in: app)
        XCTAssertTrue(kit.waitForValue(kit.element("cat.name", in: app), "milo"))
        XCTAssertTrue(kit.element("cat.image", in: app).exists)
        XCTAssertFalse(kit.element("cat.error", in: app).exists)
        XCTAssertFalse(kit.element("cat.retry", in: app).exists)
    }

    @MainActor
    func testNextCyclesLunaLeoMilo() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self
        let name = kit.element("cat.name", in: app)

        XCTAssertTrue(kit.waitForValue(name, "milo"))
        for expected in ["luna", "leo", "milo"] {
            kit.tapButton("cat.next", in: app)
            XCTAssertTrue(kit.waitForValue(name, expected), "expected \(expected)")
        }
    }

    @MainActor
    func testDiscoveryInitiallySelectedAndIdentifiersUnique() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self

        XCTAssertTrue(kit.waitForValue(kit.element("cat.name", in: app), "milo"))
        XCTAssertTrue(app.buttons["nav.discovery"].isSelected)
        XCTAssertFalse(app.buttons["nav.favorites"].isSelected)

        let present = [
            "cat.image", "cat.name", "cat.next", "cat.favorite",
            "nav.discovery", "nav.favorites",
            "breed.all", "breed.tabby", "breed.siamese", "breed.selection"
        ]
        for identifier in present {
            XCTAssertEqual(kit.count(of: identifier, in: app), 1, "\(identifier) must resolve to exactly one element")
        }
        for identifier in ["cat.loading", "cat.error", "cat.retry", "favorites.empty"] {
            XCTAssertEqual(kit.count(of: identifier, in: app), 0, "\(identifier) must be absent on a loaded discovery screen")
        }

        for identifier in ["nav.discovery", "nav.favorites", "cat.next", "cat.favorite", "breed.all", "breed.tabby", "breed.siamese"] {
            kit.assertHittable(app.buttons[identifier])
        }
    }
}
