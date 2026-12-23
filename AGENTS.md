# AGENTS.md — LoopCaregiver

LoopCaregiver is an iOS + watchOS app that lets a caregiver follow a Looper
(glucose, IOB/COB, predictions) and send remote commands (bolus, carbs,
overrides) through Nightscout. It sends dosing commands, so correctness and
clear user feedback matter more than anything else.

## Layout

- `LoopCaregiver.xcworkspace`: open this, not the project.
- `LoopCaregiver/LoopCaregiver.xcodeproj`: app targets:
  - `LoopCaregiver/`: iPhone app (SwiftUI). Views are under `Views/{Home,Actions,Charts,Settings}`.
  - `LoopCaregiverWatchApp/`, `LoopCaregiverWatchAppExtension/`: the Watch app and its complications.
  - `LoopCaregiverWidgetExtension/`, `LoopCaregiverIntentExtension/`: home-screen widgets and intents.
  - `LoopCaregiverTests/`: app unit tests (XCTest).
  - `Scripts/capture-build-details.sh`: writes `BuildDetails.plist` at build time.
- `LoopCaregiverKit/`: a local Swift package shared by every target.
  - `LoopCaregiverKit`: models, Core Data (`Resources/LoopCaregiver.xcdatamodeld`), Nightscout data source, OTP, remote commands, deep links, watch connectivity.
  - `LoopCaregiverKitUI`: SwiftUI shared by the app, the watch and the widgets.
  - `Tests/LoopCaregiverKitTests`: package tests (XCTest).
- Dependencies (SPM): `LoopKit/LoopKit` @ `dev`, `gestrich/NightscoutKit` @ `feature/2023-07/bg/remote-commands`, `mattrubin/OneTimePassword` @ `develop`. These are branch pins, so `Package.resolved` decides what actually builds.
  - Since December 2026, LoopKit's `dev` is what used to be `next-dev`, and the old `dev` is archived as `dev-3.14`. `Package.resolved` still pins LoopKit to a revision from the old line. Don't run "Update to Latest Package Versions" or delete `Package.resolved`: that would pull in the new `dev`, which Caregiver `dev` isn't built for. Ask Pete before changing the LoopKit pin.
- `LoopConfigOverride.xcconfig` (repo root, plus an optional `../../LoopConfigOverride.xcconfig`): display name, bundle ID, team ID, compilation flags (`SIMULATORS_ENABLED`, `DEBUG_FEATURES_ENABLED`).
- `fastlane/`, `.github/workflows/`: Browser Build (GitHub Actions → TestFlight). See `fastlane/testflight.md`.
- `.circleci/config.yml` is stale (it builds `Loop.xcworkspace` on Xcode 14). Ignore it.

## Build and test

Tested with Xcode 27.1. Run these from the repo root. Code signing isn't needed for simulator builds.

```sh
# App (builds the watch app, widgets and intents as dependencies)
xcodebuild -workspace LoopCaregiver.xcworkspace -scheme LoopCaregiver \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build

# App unit tests
xcodebuild -workspace LoopCaregiver.xcworkspace -scheme LoopCaregiverTests \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test

# Package tests
xcodebuild -workspace LoopCaregiver.xcworkspace -scheme LoopCaregiverKitTests \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

- Use `-derivedDataPath <scratch dir>` so builds from different worktrees don't share DerivedData.
- SwiftLint runs as a build phase if it is installed (`.swiftlint.yml`, which opts in to all rules apart from a disabled list). New code should produce no new lint warnings.
- The build doesn't depend on a running Nightscout. `SIMULATORS_ENABLED` turns on simulated data sources for previews and demos.

## Release / TestFlight

- Users build the app themselves. There is no App Store release. Most users fork the repo and run the GitHub Actions in order: `1. Validate Secrets`, `2. Add Identifiers`, `3. Create Certificates`, `4. Build LoopCaregiver`. Fastlane lanes: `caregiver_build`, `caregiver_release` (upload_to_testflight), `caregiver_identifier`, `certs`.
- `4. Build LoopCaregiver` runs every Sunday. It builds when there are new upstream commits, and on the 2nd Sunday of each month regardless. On `LoopKit/LoopCaregiver` itself it fails every week because the repo has no `GH_PAT` secret. That's expected and says nothing about the code.
- Whatever lands on `dev` reaches users' TestFlight builds within a week, through the auto-update. Treat a merge to `dev` as a release.
- The workflow and fastlane files are kept in step with LoopWorkspace (the loopandlearn maintainers handle this). Coordinate before changing them.

## Branches

- `dev` is the default branch and the target for PRs (LoopKit/LoopCaregiver).
- `loopcare` (on `ps2/LoopCaregiver`) is LoopCaregiver 2.0. It builds on Loop's current `dev` (formerly `next-dev`): forked LoopKit and NightscoutKit, LoopAlgorithm, iOS 17 / watchOS 10. It adds the LoopSight backend (formerly LoopCare; some `loopcare` identifiers are kept on purpose): the Looper backend enum, Core Data model 3, and circle join with P-256 keys. Don't merge it into `dev` without Pete.

## Conventions

- Swift and SwiftUI, 4-space indent. Each file starts with the Xcode header comment. Views take a `LooperService`, `RemoteDataServiceManager` and `CaregiverSettings`.
- Tests are XCTest, structured as `// Arrange`, `// Act`, `// Assert`, with names like `testThing_WhenCondition_Result`.
- Commit subjects are short and imperative (for example "Fix inverted condition on the max glucose count log"). Use one PR per fix, against `dev`.
- To change the Core Data schema, add a new model version (`LoopCaregiver N.xcdatamodel`), update `.xccurrentversion`, and make sure lightweight migration from the previous version still works.
- Any UI that confirms a dose (bolus, carbs) has to say clearly what will be sent, and to whom, and has to report whether it was delivered.
- Building with Xcode 26/27 has caused SwiftUI layout regressions (see #68, #74, #75). Check every change on a current iOS simulator.
