import XCTest

final class PersistenceUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFavoritesSurviveRelaunchAndRemovalPersists() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self
        let name = kit.element("cat.name", in: app)

        XCTAssertTrue(kit.waitForValue(name, "milo"))
        kit.tapButton("cat.favorite", in: app)
        kit.tapButton("cat.next", in: app)
        XCTAssertTrue(kit.waitForValue(name, "luna"))
        kit.tapButton("cat.favorite", in: app)

        // First relaunch without the reset flag: both cats survive, in insertion order.
        kit.relaunch(app, scenario: "success")
        kit.tapButton("nav.favorites", in: app)
        let milo = kit.element("favorite.milo", in: app)
        let luna = kit.element("favorite.luna", in: app)
        XCTAssertTrue(milo.waitForExistence(timeout: kit.timeout))
        XCTAssertTrue(luna.waitForExistence(timeout: kit.timeout))
        XCTAssertEqual(milo.value as? String, "milo")
        XCTAssertEqual(luna.value as? String, "luna")
        XCTAssertLessThan(milo.frame.minY, luna.frame.minY)

        kit.tapButton("favorite.remove.luna", in: app)
        XCTAssertTrue(kit.waitForNonexistence(luna))

        // Second relaunch: the removal survived as well.
        kit.relaunch(app, scenario: "success")
        kit.tapButton("nav.favorites", in: app)
        XCTAssertTrue(kit.element("favorite.milo", in: app).waitForExistence(timeout: kit.timeout))
        XCTAssertFalse(kit.element("favorite.luna", in: app).exists)
        XCTAssertFalse(kit.element("favorites.empty", in: app).exists)
    }

    @MainActor
    func testResetClearsFavorites() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self

        XCTAssertTrue(kit.waitForValue(kit.element("cat.name", in: app), "milo"))
        kit.tapButton("cat.favorite", in: app)
        kit.tapButton("nav.favorites", in: app)
        XCTAssertTrue(kit.element("favorite.milo", in: app).waitForExistence(timeout: kit.timeout))

        app.terminate()
        let resetApp = kit.launch(scenario: "success", reset: true)
        kit.tapButton("nav.favorites", in: resetApp)
        XCTAssertTrue(kit.element("favorites.empty", in: resetApp).waitForExistence(timeout: kit.timeout))
        XCTAssertFalse(kit.element("favorite.milo", in: resetApp).exists)
    }
}
