import XCTest
@testable import Catinder

final class LaunchConfigurationTests: XCTestCase {
    @MainActor func testSuccessScenarioDoesNotFailFirst() async throws {
        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "success"])
        XCTAssertEqual(configuration.scenario, .success)
        XCTAssertFalse(configuration.failFirst)
    }

    @MainActor func testFailFirstScenarioFailsFirst() async throws {
        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "fail-first"])
        XCTAssertEqual(configuration.scenario, .failFirst)
        XCTAssertTrue(configuration.failFirst)
    }

    @MainActor func testLoadingScenarioDoesNotFailFirst() async throws {
        let configuration = LaunchConfiguration(environment: ["CATINDER_SCENARIO": "loading"])
        XCTAssertEqual(configuration.scenario, .loading)
        XCTAssertFalse(configuration.failFirst)
    }

    @MainActor func testMissingOrUnknownScenarioFallsBackToOfflineFixture() async throws {
        for environment in [[:], ["CATINDER_SCENARIO": "bogus"], ["CATINDER_SCENARIO": ""]] as [[String: String]] {
            let configuration = LaunchConfiguration(environment: environment)
            XCTAssertNil(configuration.scenario, "environment: \(environment)")
            XCTAssertFalse(configuration.failFirst, "environment: \(environment)")
        }
    }

    @MainActor func testResetOnlyWhenFlagIsOne() async throws {
        XCTAssertTrue(LaunchConfiguration(environment: ["CATINDER_RESET": "1"]).shouldReset)
        XCTAssertFalse(LaunchConfiguration(environment: ["CATINDER_RESET": "0"]).shouldReset)
        XCTAssertFalse(LaunchConfiguration(environment: ["CATINDER_RESET": "true"]).shouldReset)
        XCTAssertFalse(LaunchConfiguration(environment: [:]).shouldReset)
    }
}
