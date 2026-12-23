---
status: current
---

# iOS app guide

The native iPhone and iPad app in `ios/`, in Swift and SwiftUI for iOS 27, is
built and tested the way
[Groceries](https://github.com/jubishop/groceries/blob/main/docs/ios-app.md) and
[Screenr](https://github.com/jubishop/screenr/blob/main/ios/README.md) are.
[`ios/AGENTS.md`](../ios/AGENTS.md) holds its coding rules. Everything here
runs from the repository root on the command line, without opening Xcode. It
needs macOS 27 with Xcode 27 or later and an iOS 27 Simulator runtime, which
`xcodebuild -downloadPlatform iOS` installs.

## Layout

| Path | Contents |
| --- | --- |
| `ios/PantryDates.xcodeproj` | The PantryDates app, the PantryDatesAppTests and PantryDatesUITests targets, and the shared PantryDates scheme. |
| `ios/Config/` | The `.xcconfig` build settings. |
| `ios/PantryDates/` | The app target: the app lifecycle, its SwiftUI views, assets, and `Info.plist`. |
| `ios/PantryDatesAppTests/` | Hosted tests, which run inside Pantry Dates Dev. |
| `ios/PantryDatesUITests/` | XCUITest UI tests. |
| `ios/PantryDatesKit/` | A local Swift package of the app's logic: `Sources/PantryDatesKit` and `Tests/PantryDatesKitTests`. |
| `ios/PantryDates.xctestplan` | The scheme's test plan, which the checks run. |

`PantryDates/`, `PantryDatesAppTests/`, and `PantryDatesUITests/` are
synchronized folders: a file added on disk joins its target with no
`project.pbxproj` change. PantryDatesKit builds for macOS as well as iOS, so
`swift test` runs its tests on the Mac. It depends on GRDB and on
[AppTelemetry](../Packages/AppTelemetry/README.md), the `ios-app` bundle's
Sentry package, by path.

## Variants

The Debug configuration builds Pantry Dates Dev, and the Release configuration
builds Pantry Dates. Xcode builds local packages without optimization only
under a configuration named Debug, so the names stay Debug and Release.

| Setting | Pantry Dates Dev (Debug) | Pantry Dates (Release) |
| --- | --- | --- |
| Bundle ID | `com.artisanalsoftware.pantrydates.dev` | `com.artisanalsoftware.pantrydates` |
| Runs on | The Simulator | iPhones and iPads, through TestFlight and the App Store |
| Sentry | Never starts | Reports, except in the Simulator |
| [Icon](#app-icons) | `DevAppIcon`, purple with a striped header | `AppIcon`, yellow with a blue header |

`Config/Base.xcconfig` holds the shared settings, `Dev.xcconfig` and
`Release.xcconfig` the variant values, and `PantryDates.xcconfig`,
`PantryDatesAppTests.xcconfig`, and `PantryDatesUITests.xcconfig` the target
settings. `Config/Version.xcconfig` holds the marketing version, and local
builds are build 1. The app target's Record Git Commit build phase writes the
commit's full SHA to the built `Info.plist` as `GitCommit`.
`PantryDates/Info.plist` passes the variant to the app, which reads it and the
build's own values through PantryDatesKit's `AppConfiguration` and stops at
launch when one is missing or invalid.

## App icons

The icon is a strawberry on a calendar page, for food and dates, drawn in the
[clip art](https://github.com/jubishop/groceries/blob/main/docs/clip-art.md#style-guide)'s
colors and style. `PantryDates/AppIcon.icon` and `DevAppIcon.icon` are Icon
Composer documents, whose source is text: SVG layers in `Assets/`, and
`icon.json`, which stacks them and says how they change with the appearance:

- **Light and dark:** each has its own background.
- **Clear and tinted:** iOS turns the drawing gray, so `icon.json` darkens the
  strawberry to keep it clear of the page.
- **Liquid Glass:** the calendar has it, and the strawberry stays flat.

`PANTRYDATES_APP_ICON` in each variant's `.xcconfig` file picks its document.
Dev has its own background, `header.svg`, and `rings.svg`. The other layers are
the same in both, since a document can't link to another's, so change them
together.

To see a change without building, render each document with Icon Composer's
`ictool`, whose renditions are `Default`, `Dark`, `ClearLight`, `ClearDark`,
`TintedLight`, and `TintedDark`:

```sh
"$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool" \
  ios/PantryDates/AppIcon.icon --export-image --output-file .build/icon.png \
  --platform iOS --rendition Dark --width 60 --height 60 --scale 3
```

A Simulator that already has the app can keep showing its old icon after an
install, so uninstall the app there first.

The agent chose it on 2026-12-22 over three other ideas, compared at App Store,
Home Screen, and Settings sizes beside Groceries' white cart on green:

- **A slice of bread as a calendar page:** looked like a waffle at Settings
  size.
- **A milk carton with a calendar on its front:** its days blurred away at
  Settings size, leaving only the milk.
- **An orange slice as a clock:** the boldest, but it says time, not dates.

On the page, an apple suggested a school calendar, and a cheese wedge faded
when tinted. Yellow keeps the icon apart from Groceries' green.

## Local database

PantryDatesKit's `AppDatabase` opens a GRDB `DatabaseQueue` at
`Application Support/Database/db.sqlite`, where version 1.0 put it, and runs
its migrations at launch. Version 1.0 shipped migrations `v1` to `v13`, so
those never change. When the database can't open, the app shows why instead of
the food. Debug builds set GRDB's `eraseDatabaseOnSchemaChange`, so Dev starts
over when a migration that already ran changes. Tests open their own database
in a temporary directory.

For a new persisted field, add the model's property and a migration, then
update the views that add, edit, and display it.

## Sentry and feedback

PantryDatesKit's `SentryReporter` starts Sentry through AppTelemetry as the app
launches, in the `pantrydates-ios` project. Only a Release build on a device
reports: Dev, and any build in the Simulator, never starts Sentry.

No report or log holds a food's name or notes, which
`SentryReporterTests` and `LoggingTests` prove on what the SDK would send:

- **The app's failures:** a report and its log line hold what the app was
  doing, as `AppFailure` names it, and the error's domain and code. An error's
  description can quote the food, as a database error's does.
- **Crashes:** a crash keeps its type, signal, and stacks, and loses its
  reason, user info, and other text, which can describe what is on screen.
  AppTelemetry's `crashText: .drop` removes
  [all of it](../Packages/AppTelemetry/README.md#decisions), with the registers
  and stack addresses that can hold text and iOS's raw diagnostic of a crash.
- **Breadcrumbs:** screens and taps lose their titles and labels.
- **Hangs and MetricKit's diagnostics:** kept whole, with iOS's raw diagnostic
  attached, since they hold only measurements and stacks.
- **The person:** a report has no user ID or IP address, and Sentry drops the
  city, region, and country it derives from the sender's connection.

On 2026-12-22, a temporary Release build that reported from the Simulator sent
an error, a feedback message, and two crashes with a food's name in their text.
Sentry received all four without the name, which the device's own crash file did
hold.

**Send Feedback,** in the current items' toolbar, takes a message and sends it
as Sentry user feedback. It attaches no screenshots, which would show the
food, and no logs. The device keeps feedback sent offline until it is back
online. A build that doesn't report shows the form but can't send.

[Sentry triage](sentry-triage.md) says what the reports look like.

## Run tests

`bin/check-ios` runs everything; see
[checks](development-workflow.md#checks). To run PantryDatesKit's tests on the
Mac, by suite or by test:

```sh
swift test --package-path ios/PantryDatesKit --filter AppDatabaseTests
```

UI tests launch Pantry Dates Dev with environment settings that only Dev
reads:

| Setting | Effect |
| --- | --- |
| `PANTRYDATES_FRESH_DATA=1` | Starts from an empty database, as at first launch |
| `PANTRYDATES_SAMPLE_ICONS=1` | Suggests the milk icon for every food, rather than ask Apple Intelligence |
| `PANTRYDATES_FAKE_FEEDBACK=1` | Has Send Feedback accept a message and drop it |
| `PANTRYDATES_ANIMATIONS=0` | Turns UIKit's animations off, since a [lost animation stop](https://github.com/jubishop/groceries/blob/main/docs/ios-app.md#toolchain-notes) leaves XCTest waiting |

In the Simulator, name the target and suite with `-only-testing`, with `udid`
set as in [run the Dev app](#run-the-dev-app):

```sh
env -u SDKROOT xcodebuild test -project ios/PantryDates.xcodeproj \
  -scheme PantryDates -destination "platform=iOS Simulator,id=$udid" \
  -derivedDataPath .build/xcode/dev -parallel-testing-enabled NO \
  -only-testing:PantryDatesUITests/ItemTests
```

## Run the Dev app

Use a Simulator of your own rather than one another checkout may have booted.
Name an iPad, such as "iPad Air 11-inch (M4)", to run it there:

```sh
udid=$(xcrun simctl create pantrydates-dev "iPhone 18 Pro" \
  com.apple.CoreSimulator.SimRuntime.iOS-27-0)
xcrun simctl boot "$udid"
# The keyboard's slide-to-type introduction would cover UI tests' taps.
xcrun simctl spawn "$udid" defaults write com.apple.keyboard.preferences \
  DidShowContinuousPathIntroduction -bool true
env -u SDKROOT xcodebuild build -project ios/PantryDates.xcodeproj \
  -scheme PantryDates -destination "platform=iOS Simulator,id=$udid" \
  -derivedDataPath .build/xcode/dev
xcrun simctl install "$udid" \
  .build/xcode/dev/Build/Products/Debug-iphonesimulator/PantryDates.app
xcrun simctl launch "$udid" com.artisanalsoftware.pantrydates.dev
```

Run `xcrun simctl delete "$udid"` when you are done.
