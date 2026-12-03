import XCTest

final class BreedFilterUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSelectionValueAndFilteredCycles() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self
        let name = kit.element("cat.name", in: app)
        let selection = kit.element("breed.selection", in: app)

        XCTAssertTrue(kit.waitForValue(name, "milo"))
        XCTAssertEqual(selection.value as? String, "all")

        kit.tapButton("breed.tabby", in: app)
        XCTAssertTrue(kit.waitForValue(selection, "tabby"))
        XCTAssertTrue(app.buttons["breed.tabby"].isSelected)
        XCTAssertTrue(kit.waitForValue(name, "milo"))
        for expected in ["leo", "milo"] {
            kit.tapButton("cat.next", in: app)
            XCTAssertTrue(kit.waitForValue(name, expected), "tabby cycle expected \(expected)")
        }

        kit.tapButton("breed.siamese", in: app)
        XCTAssertTrue(kit.waitForValue(selection, "siamese"))
        XCTAssertTrue(kit.waitForValue(name, "luna"))
        kit.tapButton("cat.next", in: app)
        XCTAssertTrue(kit.waitForValue(name, "luna"), "the siamese cycle has only luna")

        kit.tapButton("breed.all", in: app)
        XCTAssertTrue(kit.waitForValue(selection, "all"))
        XCTAssertTrue(kit.waitForValue(name, "luna"))
    }

    @MainActor
    func testFilterPersistsAcrossRelaunchAndResetRestoresAll() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self

        XCTAssertTrue(kit.waitForValue(kit.element("cat.name", in: app), "milo"))
        kit.tapButton("breed.siamese", in: app)
        XCTAssertTrue(kit.waitForValue(kit.element("cat.name", in: app), "luna"))

        // A plain relaunch keeps the filter and requests a cat for it.
        kit.relaunch(app, scenario: "success")
        XCTAssertTrue(kit.waitForValue(kit.element("breed.selection", in: app), "siamese"))
        XCTAssertTrue(kit.waitForValue(kit.element("cat.name", in: app), "luna"))

        // A reset launch restores the unfiltered view.
        app.terminate()
        let resetApp = kit.launch(scenario: "success", reset: true)
        XCTAssertTrue(kit.waitForValue(kit.element("breed.selection", in: resetApp), "all"))
        XCTAssertTrue(kit.waitForValue(kit.element("cat.name", in: resetApp), "milo"))
    }

    @MainActor
    func testSwitchingFiltersKeepsFavoritesAndFilteredCatCanBeSavedAndRemoved() throws {
        let app = CatinderUITestKit.launch(scenario: "success", reset: true)
        let kit = CatinderUITestKit.self
        let name = kit.element("cat.name", in: app)

        XCTAssertTrue(kit.waitForValue(name, "milo"))
        kit.tapButton("cat.favorite", in: app)

        kit.tapButton("breed.siamese", in: app)
        XCTAssertTrue(kit.waitForValue(name, "luna"))
        kit.tapButton("cat.favorite", in: app)

        kit.tapButton("breed.tabby", in: app)
        XCTAssertTrue(kit.waitForValue(name, "milo"))

        kit.tapButton("nav.favorites", in: app)
        XCTAssertTrue(kit.element("favorite.milo", in: app).waitForExistence(timeout: kit.timeout))
        XCTAssertTrue(kit.element("favorite.luna", in: app).waitForExistence(timeout: kit.timeout))

        // The cat saved under the siamese filter can be removed again.
        kit.tapButton("favorite.remove.luna", in: app)
        XCTAssertTrue(kit.waitForNonexistence(kit.element("favorite.luna", in: app)))
        XCTAssertTrue(kit.element("favorite.milo", in: app).exists)

        // Switching filters afterwards leaves the remaining favorite untouched.
        kit.tapButton("nav.discovery", in: app)
        kit.tapButton("breed.all", in: app)
        XCTAssertTrue(kit.waitForValue(kit.element("breed.selection", in: app), "all"))
        kit.tapButton("nav.favorites", in: app)
        XCTAssertTrue(kit.element("favorite.milo", in: app).waitForExistence(timeout: kit.timeout))
        XCTAssertFalse(kit.element("favorite.luna", in: app).exists)
    }
}
