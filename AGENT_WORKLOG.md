# Agent worklog

## Disclosure

This homework was produced with an AI agent pipeline. The human user gave the request and reviews and
approves every commit and push; no commit or push was made by an agent.

1. Claude Haiku: read-only scan of the starter repository (files, targets, tests, CI).
2. Claude Opus 5.5: read-only analysis, architecture plan, test plan and acceptance criteria.
3. Claude Sonnet 5.5: wrote all code, tests, the CI workflow and these documents from that plan, and ran the
   local verification described below.

## Prompts (paraphrased)

- User: implement Catinder HW4 from `README.md` and `TASKS_AND_GRADES.md`: discovery and favorites screens,
  loading and recovery, persistence, the optional breed filter, own unit and UI tests, CI, `PLAN.md` and this
  worklog. Add explanatory comments with a one-sentence summary only on genuinely complex code. Do not commit
  or push.
- Haiku brief: scan the repo and report targets, build settings, test targets, fixture API and CI.
- Opus brief: produce a complete plan (architecture, state machine, identifiers, tests, CI, ordered steps,
  acceptance criteria) without writing code.
- Sonnet brief: implement the plan faithfully, run the build and tests after each step, adapt only where
  reality contradicts the plan, record every deviation, never fabricate results.

## Decisions and rationale

- UIKit with a tab bar controller: tab bar items give `nav.discovery` / `nav.favorites` as always-available
  controls, and both screens stay alive so switching never triggers a request.
- Loading shield: an accessibility-element overlay over the content makes `cat.next` and `cat.favorite` exist
  but not be hittable while loading; hiding them or only disabling them would not satisfy the contract.
- JSON file with atomic synchronous writes instead of `UserDefaults`: the data is on disk before
  `XCUIApplication.terminate()` can kill the process.
- Every breed tap requests a cat; a response for a filter that is no longer active is discarded and
  re-requested rather than cancelled, because the fixture cursor has already advanced.
- Reset is performed in `AppDependencies.make` before the store loads, so a reset launch never shows old
  favorites; only the exact value `CATINDER_RESET=1` resets.
- One `FixtureCatService` per process, owned by the app delegate. A new instance per launch is what makes
  every filter start at its first cat after a relaunch.
- No shared scheme and no project edits: filesystem-synchronized groups pick up new files automatically.
- `Catinder/Fixtures.swift` is untouched and CI diffs it against the initial commit.

## Review notes (deviations from the plan)

- The card and the error area share one fixed-height container inside the content stack, so the layout does
  not jump between states and the spinner has a stable centre (the plan listed them as separate stack items).
- `SceneDelegate` uses a guarded cast with `preconditionFailure` instead of a force cast.
- `TestSupport.waitUntil` is non-throwing (the plan said `async throws`); it records an XCTest failure on
  timeout, so nothing needs to throw.
- `StateFileStorage.erase` logs a failure to remove an existing file; a missing file is silently fine.
- `grep -rn "// Summary:" Catinder CatinderTests CatinderUITests` counts 17 Summary lines in Swift;
  `test.yml` carries two more `# Summary:` lines.
- Final static review by Opus 5.5 (verdict: ready after fixes) found one race in the UI tests: asserting the
  loading state inside the 1 s `success` window. It was removed (`testSuccessShowsMiloAndEnablesActions`);
  the loading state is covered by the 30 s `loading` scenario test instead. This review was static only,
  because the simulator could not boot on this machine.

## Verification log

Only commands that were actually run are listed.

- `xcodebuild ... -derivedDataPath /tmp/catinder-derived build-for-testing`: `** TEST BUILD SUCCEEDED **`
  after each implementation step.
- `swift test` in a throw-away SwiftPM package outside the repository (macOS, symlinked sources, Swift 6.2.4,
  main-actor default isolation, language mode 5): 28 tests (27 new unit tests plus the starter fixture test),
  0 failures. This is a supplement; it is not the iOS simulator run.
- Local CI gate snippet run against a real xcresult: reads `result`, `totalTestCount`, `passedTests`,
  `failedTests`, `skippedTests` correctly.
- Simulator test runs (`test-without-building` with `-only-testing:CatinderTests` and
  `-only-testing:CatinderUITests/CatinderUITests`, destination `platform=iOS Simulator,name=iPhone 17`):
  NOT COMPLETED. Both attempts (about 15 s each) ended with `** TEST EXECUTE FAILED **` and
  xcresult summary `result: Failed`, `totalTestCount: 2`, `passedTests: 0`, because the simulator could not boot:
  `Unable to boot device due to insufficient system resources ... maxFiles: 30720, openFiles: 28134,
  enforcedFilesBuffer: 3020`. `xcrun simctl boot` printed the same error. `kern.num_files` stayed between 28023
  and 28134 for about 15 minutes; roughly 19,000 of those descriptors belong to Docker Desktop processes. This
  is a host infrastructure limit, not a test result: no UI test and no hosted unit test has run on the
  simulator yet, so the UI tests (including the loading-shield hittability assertions and the `nav.*`
  uniqueness assertions) are unverified. The full README command was therefore not run.
- Local CI gate snippet, run against that failed bundle, printed `Test result is Failed (2 failed)` and wrote
  the table row `| Failed | 2 | 0 | 2 | 0 |`, so the gate fails correctly and the jq keys exist.

- CI run on commit `1375630367648b4f722d6170d0bbffe8b0780fc1` (branch `hw4-catinder`), workflow "Catinder tests",
  https://github.com/Kyrylo0206/apd-hw-4/actions/runs/47195522003: conclusion `success`. Both jobs passed.
  `repo-checks` passed (Fixtures guard, evidence docs, reserved name). `test` on `macos-15` passed every step:
  Select Xcode, Check simulator, Build for testing (`** TEST BUILD SUCCEEDED **`), Run tests, Check test summary
  (the xcresult gate that fails on zero tests or a result other than Passed), Upload xcresult. From the
  `xcodebuild` log of that run: the unit test bundle `Executed 28 tests, with 0 failures` (12.6 s) and the UI
  test bundle `Executed 14 tests, with 0 failures` (362 s), 42 tests in total, run serially on the iPhone 17
  simulator with an iOS 26 runtime. This confirms on iOS 26 that the `nav.*` identifiers resolve to exactly one
  element and that `cat.next` and `cat.favorite` are not hittable while loading.
- The README command itself (`xcodebuild ... test`) has not been run on this machine; CI ran the equivalent
  `build-for-testing` plus `test-without-building` with `-parallel-testing-enabled NO`.

## Known limitations

- The iOS simulator tests were verified in CI only, not locally (host open-file limit, see the verification log).
- XCUITest timing: the success scenario holds each request for one second.
- Image rendering is only checked through the existence of the `cat.image` accessibility element.
