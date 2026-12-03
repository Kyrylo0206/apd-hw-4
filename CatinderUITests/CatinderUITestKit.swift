import XCTest

enum CatinderUITestKit {
    static let timeout: TimeInterval = 10

    @MainActor
    static func launch(scenario: String?, reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        var environment = app.launchEnvironment
        environment["CATINDER_SCENARIO"] = scenario
        environment["CATINDER_RESET"] = reset ? "1" : nil
        app.launchEnvironment = environment
        app.launch()
        return app
    }

    @MainActor
    static func relaunch(_ app: XCUIApplication, scenario: String?) {
        app.terminate()
        var environment = app.launchEnvironment
        environment["CATINDER_SCENARIO"] = scenario
        environment["CATINDER_RESET"] = nil
        app.launchEnvironment = environment
        app.launch()
    }

    @MainActor
    static func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    static func count(of identifier: String, in app: XCUIApplication) -> Int {
        app.descendants(matching: .any).matching(identifier: identifier).count
    }

    @MainActor
    static func tapButton(_ identifier: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[identifier]
        XCTAssertTrue(button.waitForExistence(timeout: timeout), "\(identifier) does not exist", file: file, line: line)
        button.tap()
    }

    // The value of an element is only readable while it exists, and cat.name disappears for a
    // second on every request. Reading it in a hand-written loop would race with that, so the wait
    // is a predicate expectation on `value`, which XCTest re-evaluates until it holds or times out.
    // Summary: Waits for an accessibility value to appear without racing the loading state.
    @MainActor
    static func waitForValue(_ element: XCUIElement, _ value: String, timeout: TimeInterval = CatinderUITestKit.timeout) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", value),
            object: element
        )
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    static func waitForNonexistence(_ element: XCUIElement, timeout: TimeInterval = CatinderUITestKit.timeout) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"),
            object: element
        )
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    static func valueStaysUnchanged(_ element: XCUIElement, _ value: String, for duration: TimeInterval) -> Bool {
        let changed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value != %@", value),
            object: element
        )
        changed.isInverted = true
        return XCTWaiter().wait(for: [changed], timeout: duration) == .completed
    }

    @MainActor
    static func assertNotHittable(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.exists, "\(element) should exist while covered", file: file, line: line)
        XCTAssertFalse(element.isHittable, "\(element) should not be hittable", file: file, line: line)
    }

    @MainActor
    static func assertHittable(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(element) does not exist", file: file, line: line)
        XCTAssertTrue(element.isHittable, "\(element) should be hittable", file: file, line: line)
    }
}
