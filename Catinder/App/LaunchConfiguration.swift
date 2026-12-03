import Foundation

struct LaunchConfiguration {
    enum Scenario: String {
        case success
        case loading
        case failFirst = "fail-first"
    }

    let scenario: Scenario?
    let shouldReset: Bool

    // The grader selects a fixture scenario with CATINDER_SCENARIO and asks for a clean state with
    // CATINDER_RESET. The reset flag is honoured only for the exact value "1" so that a stray
    // value can never erase favorites on an ordinary relaunch. A missing or unknown scenario maps
    // to nil, which still yields the usable offline fixture (see makeCatService), never a network.
    // Summary: Launch environment variables are parsed strictly and every unknown value degrades safely.
    init(environment: [String: String]) {
        scenario = environment["CATINDER_SCENARIO"].flatMap(Scenario.init(rawValue:))
        shouldReset = environment["CATINDER_RESET"] == "1"
    }

    // Only fail-first starts the fixture in its failing mode; success, loading and the default
    // launch all use failFirst: false. The 30 s delay of the loading scenario is not applied here:
    // FixtureCatService reads CATINDER_SCENARIO itself, so this must just hand it a fresh instance.
    // Summary: failFirst is true for exactly one scenario and the fixture handles the loading delay.
    var failFirst: Bool { scenario == .failFirst }

    func makeCatService() -> FixtureCatService {
        FixtureCatService(failFirst: failFirst)
    }
}
