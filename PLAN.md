# Catinder HW4 plan

## Goal

A two-screen UIKit app. Discovery shows one cat at a time from the provided offline `FixtureCatService`,
Favorites lists the saved cats. Everything required by `TASKS_AND_GRADES.md` is implemented, including
the optional breed filter (bonus). Favorites and the selected filter survive app termination.
`Catinder/Fixtures.swift`, `Catinder.xcodeproj` and the `CatinderUITests` target are left untouched.

## Architecture

- UIKit, no storyboards. Root is a `UITabBarController` with two tabs, each wrapped in a
  `UINavigationController`. Tab 0 is Discover and is selected at launch. Both view controllers stay
  alive, so switching tabs never reloads discovery or starts a request.
- Composition root: `CatinderApp` (the app delegate) owns `AppDependencies` as a stored property. UIKit
  creates the delegate before any scene connects, so the launch-time reset runs before the first screen.
  `SceneDelegate` only borrows the dependencies and installs `RootTabBarController`.
- `AppDependencies` holds exactly one `CatService` (a new `FixtureCatService` per process) and one
  `CatinderStore`. Order inside `make`: erase the state file when reset is requested, then load the
  store, then create the service.
- `LaunchConfiguration` parses `CATINDER_SCENARIO` (`success`, `loading`, `fail-first`; anything else
  falls back to the offline fixture) and `CATINDER_RESET` (reset only for the exact value `1`).
  `failFirst` is true only for `fail-first`. The 30 second delay of `loading` is applied by the fixture.

File map:

| Path | Responsibility |
|---|---|
| `Catinder/CatinderApp.swift`, `SceneDelegate.swift` | composition root, window setup |
| `Catinder/App/` | `LaunchConfiguration`, `AppDependencies`, `RootTabBarController`, `AccessibilityID` |
| `Catinder/Model/BreedFilter.swift` | `all`, `tabby`, `siamese` and their breed id / title |
| `Catinder/Persistence/` | `PersistedState` (Codable), `StateFileStorage` (JSON file), `CatinderStore` |
| `Catinder/Discovery/` | `DiscoveryViewModel` (state machine), `DiscoveryViewController`, `LoadingShieldView` |
| `Catinder/Favorites/` | `FavoritesViewController` (scroll view + stack), `FavoriteRowView` |
| `CatinderTests/` | unit tests and the controllable test double |
| `CatinderUITests/` | UI tests plus `CatinderUITestKit` helpers |

## Discovery state machine

States: `idle`, `loading`, `loaded(Cat)`, `failed`. Transitions: idle to loading on start; loading to
loaded or failed when the request ends; loaded or failed back to loading on next, retry or a breed tap.

- At most one request is in flight. A second `next`, `retry` or `favorite` while loading is ignored, and
  the controls are also disabled in the UI.
- Retry asks the same service instance for the next result (the fixture fails only its first call).
- Changing the filter while a request is pending updates the filter and the persisted value at once. The
  pending answer belongs to the old filter, so it is discarded and exactly one new request is made for
  the new filter. The request is not cancelled because the fixture cursor already advanced.
- Every tap on a breed button requests a cat. Each filter has its own cursor in the fixture (keyed
  `breedID ?? "all"`), so tabby gives milo, leo, milo and siamese gives luna; a new service on relaunch
  starts every filter at its first cat.
- The request runs in a main-actor `Task`; awaiting the fixture sleep suspends instead of blocking, so
  the UI stays responsive.

## Hittability while loading

`cat.next` and `cat.favorite` must exist but not be hittable while a request is pending, and the
navigation controls must stay hittable. A disabled `UIButton` can still report hittable, and hiding
the buttons would make them not exist. `LoadingShieldView` is therefore a transparent overlay that is
an accessibility element itself (`cat.loadingShield`), added above the content stack and pinned to its
edges only. It covers next and favorite but never the tab bar or the breed row. The activity indicator
`cat.loading` is added after the shield so it stays visible. `cat.image` and `cat.name` are hidden, so they
are absent from the accessibility tree during loading.

## Persistence

One JSON file, `Application Support/Catinder/state.json`, written atomically and synchronously after every
mutation:

```json
{"breedFilter":"tabby","favorites":[{"breedID":"tabby","breedName":"Tabby","id":"milo","imageName":"cat.fill"}]}
```

The array order is the insertion order and the whole `Cat` is stored. A file was chosen over
`UserDefaults` because `XCUIApplication.terminate()` kills the process: a synchronous atomic write is on
disk before the call returns. Missing or corrupt files load as an empty state and never crash. An unknown
filter string decodes to `all` and never discards favorites. Reset ordering: erase, then load, then build
the UI, so a reset launch never shows or resurrects old favorites, while a plain relaunch never erases.

## Accessibility identifiers

| Identifier | Element |
|---|---|
| `cat.loading` | activity indicator, present only while loading |
| `cat.image` | image view, present when a cat is shown |
| `cat.name` | label, value is the cat id (`milo`) |
| `cat.error`, `cat.retry` | error label and retry button, present only after a failure |
| `cat.next`, `cat.favorite` | action buttons |
| `nav.discovery`, `nav.favorites` | tab bar items, discovery selected at launch |
| `favorites.empty` | empty-state label |
| `favorite.<id>` | label in a favorites row, value is the id |
| `favorite.remove.<id>` | Remove button of that row |
| `breed.all`, `breed.tabby`, `breed.siamese` | filter buttons, `isSelected` on the active one |
| `breed.selection` | label, value is `all`, `tabby` or `siamese` |

Each identifier resolves to exactly one element. Favorites use a scroll view with a stack view, not a
table view, so there is no cell reuse. The row container is not an accessibility element (it would hide
the Remove button); only the label and the button are.

## Bonus: breed filtering

Three buttons and `breed.selection` on discovery. The filter is stored in `CatinderStore`, persisted
with the favorites, restored on launch, reset to `all` by `CATINDER_RESET=1`, and never touches the
favorites list. Next and retry use the active filter.

## Milestones

- [x] M1 Launch configuration and dependency injection
- [x] M2 Persistence (state file, store, tolerant decoding)
- [x] M3 Discovery (view model, view controller, loading shield)
- [x] M4 Favorites screen and tab navigation
- [x] M5 Bonus breed filter
- [x] M6 Unit and UI tests written and passing in CI on the iPhone 17 simulator (28 unit and 14 UI tests,
  0 failures; see the verification log in `AGENT_WORKLOG.md`)
- [x] M7 CI workflow and documents written; the CI run on the implementation commit is green

## Acceptance criteria

1. Launch lands on discovery with `nav.discovery` selected; `cat.loading` shows immediately; `cat.image` and
   `cat.name` are absent; `cat.next` and `cat.favorite` exist but are not hittable; `nav.*` stay hittable.
2. Success scenario shows `milo`; next cycles `luna`, `leo`, `milo`. Fail-first shows `cat.error` and
   `cat.retry`; retry shows `milo` from the same service.
3. Favorites: empty state, idempotent add, insertion order top to bottom, remove, re-add appends, navigation
   starts no request and changes no favorites.
4. Favorites with full cat data survive relaunch; removals survive another relaunch; reset clears before the
   first screen; a plain relaunch never clears.
5. Bonus: tabby cycles `milo`, `leo`, `milo`; siamese gives `luna`; the filter survives relaunch; reset gives
   `all`; filters never change favorites.
6. At most one request in flight (unit tested) and the UI stays responsive during a request.

## Test strategy

- Unit tests (`CatinderTests`): launch configuration parsing, state file round trip, corrupt and unknown
  data, store semantics, reset ordering, and the view model driven by `ControlledCatService`, a double
  whose requests stay in flight until the test resumes them. Three integration tests use the real fixture.
  Storage always lives in a per-test temporary directory.
- UI tests (`CatinderUITests`): discovery (loading, loading scenario, fail-first, cycle, identifiers),
  favorites, persistence across relaunch, and the breed filter. The loading scenario test never waits
  for the 30 second delay. Helpers live in `CatinderUITestKit`; `HW4GradingTests` is never used.

## CI

`.github/workflows/test.yml` has two jobs. `repo-checks` (Linux) diffs `Fixtures.swift` against the initial
commit, checks that `PLAN.md` and `AGENT_WORKLOG.md` have at least 100 non-whitespace characters, and checks
that the reserved `HW4GradingTests` name is unused. `test` (macOS 15, Xcode 26.3) builds for testing, runs all
tests serially on the iPhone 17 simulator, then reads the xcresult summary and fails if zero tests ran or the
result is not Passed, and uploads the result bundle. There is no signing, archive or deployment step.

## Known risks

- Simulator and XCUITest timing: the success scenario holds a request for one second, so assertions made
  while loading must stay few.
- The tab bar accessibility on iOS 26 differs from earlier releases; the UI tests assert that each
  `nav.*` identifier resolves to exactly one element. This held in the first CI run, so the custom
  navigation fallback was not needed.
- The host machine can run out of simulator resources (open file limit), which is an infrastructure
  problem and not a test failure.
