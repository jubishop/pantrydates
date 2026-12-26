# iOS app rules

These rules apply to everything under `ios/`, in addition to the root
[`AGENTS.md`](../AGENTS.md). Read the [iOS app guide](../docs/ios-app.md) for
the layout, variants, and commands. They adapt
[Groceries](https://github.com/jubishop/groceries)' iPhone app rules.

## Project

- **No Xcode:** work from the command line and the Simulator. Write no
  `#Preview` blocks or preview content.
- **Synchronized folders:** `PantryDates/`, `PantryDatesAppTests/`, and
  `PantryDatesUITests/` are synchronized folder groups. Add, move, or delete
  files on disk; never edit `project.pbxproj` to register a file. Change it
  only for a new target, capability, or setting that cannot live in an
  `.xcconfig` file.
- **Settings:** build settings live in `Config/*.xcconfig`. Put a standard
  `Info.plist` key in `Config/PantryDates.xcconfig` as an `INFOPLIST_KEY_`
  setting when Xcode supports one, and a variant value in `Dev.xcconfig` or
  `Release.xcconfig`.
- **Code placement:** `PantryDatesKit` holds the app's logic: its settings,
  the local database, drawing picks, reports, and `@Observable` view models.
  It builds for macOS as well as iOS, for `swift test` on the Mac, so it
  imports UIKit only behind `#if canImport(UIKit)`. The app target holds the
  app lifecycle and SwiftUI: each view in its own file under `Views/`, and
  reusable UI under `Components/`.
- **Database:** change the schema only with a new migration at the end of
  `migrator` in `Migrations.swift`. Never change a migration once a build that
  ran it has shipped. Dev empties its database when the schema changes.
- **Drawings:** food shows a drawing from the shared
  [clip art](../docs/clip-art/README.md), which nothing else uses. Everything
  else is an SF Symbol. Draw a missing food in Project Starter, never here.
- **Dependencies:** GRDB, pinned to an exact release, and Sentry through the
  `ios-app` bundle's AppTelemetry package are the only third-party packages.
  Use the platform or small in-house code for everything else.
- **Privacy:** no report or log may hold a food's name or notes. Report a
  failure only through a `FailureReporter`, which keeps an error's domain and
  code but not its description, and never print or log anywhere else, which a
  test checks; see
  [Sentry and feedback](../docs/ios-app.md#sentry-and-feedback).

## Swift

- **Language:** Swift 6 mode, with complete strict concurrency and strict
  memory safety. Default actor isolation is MainActor in the app target, and
  nonisolated in PantryDatesKit and the test targets.
- **Warnings:** warnings are errors. Every build and test run ends with zero
  warnings; `bin/check-ios` enforces it.
- **Formatting:** run `bin/format-swift`. The app's build phase fails on
  unformatted Swift: 2-space indents and 100-column lines.
- **Errors:** no `try?`; use `do`/`catch`. Catch where the code can recover or
  report the failure, and otherwise propagate. Never turn an error into a
  value that looks like success. Use `fatalError()` only for impossible
  states, with a message that holds no data.
- **Safety:** no force unwraps or `try!`; use `guard` or handle the error. Do
  not use `map` or `flatMap` to unwrap optionals. Avoid `@unchecked`,
  `@retroactive`, and `unsafe` unless they are necessary.
- **Concurrency:** no `Task.detached`; use `Task { }` and keep handles for
  long-lived tasks. Prefer `@MainActor` declarations over `MainActor.run`.
  Wait with async/await or continuations, never by polling.
- **Types:** model state as enums rather than Bool flags. Prefer `struct`;
  use a `class` only for reference identity or shared mutable state. Put
  protocol conformances on the main declaration.
- **Comments:** use `//`, not doc comments, and only when needed. Do not cite
  issues, pull requests, or repository docs in code comments.

## Interface

- **Look:** use standard iOS 27 components, system fonts with Dynamic Type,
  and the `AccentColor` tint. Every screen works on iPhone Duo's inner display
  too, which the checks don't run on.
- **Accessibility:** a new or changed screen keeps its text's contrast,
  supports Dynamic Type without clipping, and keeps hit regions large enough
  to tap, and a UI test audits it with `performPantryDatesAudit()`, never
  `performAccessibilityAudit` directly. The audit fails the system's
  secondary text, section headers, red and orange text, and text toolbar
  buttons, so use `.muted`, `.danger`, and `.warning` from
  `PantryDates/TextColors.swift` and `SectionHeader`, and give toolbar buttons
  an SF Symbol and a title. `MessageView` stands in for
  `ContentUnavailableView`, which clips large text.
- **Dark mode:** a new iOS 27 Simulator ignores a switch to it until it
  restarts, so the audits check light mode. `TextColorTests` checks both, so add each new
  text color or background to it.
- **Keyboards:** never bring a keyboard back during a transition: call
  `endEditing()` before a sheet opens or a screen is pushed.

## Tests

- **Red-green:** a behavior change needs a test that fails before the change
  and passes after it.
- **PantryDatesKit:** Swift Testing, run with `swift test`. Fake system
  boundaries behind protocols so PantryDatesKit's own logic runs, and give
  each database test its own temporary directory.
- **Hosted tests:** Swift Testing in `PantryDatesAppTests`, which runs inside
  Pantry Dates Dev, only for what package tests cannot reach, such as the
  built app's settings.
- **UI journeys:** XCUITest in `PantryDatesUITests`, on an iPhone, with no
  network and no Apple Intelligence. Mark test methods that drive the app
  `@MainActor`.
- **Simulators:** never use a shared booted Simulator. `bin/check-ios`
  creates its own; for direct `xcodebuild` runs, create and delete one as the
  [guide](../docs/ios-app.md#run-the-dev-app) shows.
