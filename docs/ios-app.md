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
`swift test` runs its tests on the Mac. It depends on GRDB, and by path on
[AppTelemetry](../Packages/AppTelemetry/README.md), the `ios-app` bundle's
Sentry package, and on [ClipArt](clip-art/README.md), the `clip-art` bundle's.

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
[clip art](https://github.com/jubishop/project-starter/blob/main/bundles/clip-art/README.md#style-guide)'s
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
`Application Support/Database/db.sqlite`, where version 1.0 put it. It has three
tables, which the agent chose on 2026-12-23 for version 2.0:

- **`food`:** one row for each name, whatever its case and outer spaces, with
  its drawing's key and whether a person chose it. It outlives its entries, to
  be suggested.
- **`addition`:** one row for each item, with the food it was added as and its
  place, which the suggestions come from. Renaming an item moves its row to the
  new food, and a food left with none goes, so correcting a misspelled name
  forgets it.
- **`entry`:** one row for each expiration date, with its food, note, flag,
  place, the day it expires, and the time it was finished, which is null while
  it is current. Finished entries keep their day, except those from version 1,
  which threw it away. Current entries with the same `itemId` show as one item
  and are alike in all but the day.

An expiration is a calendar day, stored as text such as `2027-01-05`, so it
stays the same day in any time zone. Version 1 stored a UTC time, whose day the
migration reads in the phone's time zone.

### Migrations

`Migrations.swift` holds the schema's history. Version 1.0 shipped `v1` to
`v13`, so those never change. `v14` moves its tables into the three above.

At launch, `DatabaseUpdate` brings an older database up to date all at once or
not at all. It copies the database to `before-update-<seconds>.sqlite` beside
it, runs the migrations on another copy, and only then renames that over the
database, in one step. A failure, or the system stopping the app, changes
nothing. The app says when an update failed, with another try. It deletes the
copy once that is 30 days old. Debug builds set GRDB's
`eraseDatabaseOnSchemaChange`, so Dev starts over when a migration that already
ran changes.

`MigrationTests` opens made-up databases from several old versions, and
`MigrationAccountingTests` accounts for every value in a large one. To check a
real export too, which must never enter this public repository, name its file,
which the test only copies:

```sh
PANTRYDATES_EXPORT=~/export.sqlite \
  swift test --package-path ios/PantryDatesKit --filter MigrationAccounting
```

## Lists

An iPhone shows the current and finished food in two tabs. An iPad shows them in
one split view, with a picker between the search field and the list, because in
iOS 27 a split view in a tab leaves an empty strip under an iPad's tab bar the
first time that tab opens. On 2026-12-23, in an iPad Pro 13-inch (M5) Simulator,
the strip pushed the second tab 64 points down in every launch, under each of
SwiftUI's tab styles, until the tab was opened again. Opening that tab for a
moment at launch only moved the strip to the first tab in about 1 launch in 10.

Both columns set a least width, so that they fit side by side on an iPad mini in
portrait, 756 points wide on the A20 Pro. On 2026-12-24, in that Simulator, with
only the list's width set, the list covered the details at the first launch, and
at each later one was 320 points wide and ignored every swipe on its rows.

The picker is under the search field, and not in the bar, where a narrow column
or window cut "Finished" short. Both lists share the split view's one search
field, which shows the text of whichever list is open: with a field for each, a
list could stay filtered under an empty one.

## Suggestions and drawings

**Suggestions** for a new food are rows under its name field, from every food
ever added, the most often added first. Deleting a food from both lists leaves
it suggested, as in Groceries, until swiping its suggestion forgets it. Version
1 put them in the keyboard's toolbar, which iOS 27 didn't show on an iPhone.

**Drawings** come from the shared [clip art](clip-art/README.md), limited to
what expires. A food is saved without waiting for one: `FoodIllustrator` then
picks it by the set's own names, or else with Apple's on-device model, while the
app is active. Without Apple Intelligence, a food whose name the set doesn't
list shows the grocery bag. The database keeps which set a pick came from, so a
release that changes the set has every food's drawing picked again, except those
a person chose. That can be more requests than iOS lets the model take at once,
so `FoodIllustrator` then leaves the model alone for a while and goes on by
itself. A chosen drawing also stays through a rename.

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
- **Hangs and MetricKit's diagnostics:** keep their text, which holds only
  measurements, but their stacks lose the same registers and addresses.
  MetricKit's also attach iOS's raw diagnostic, which holds the device's model
  and region setting, but
  [none of the app's text](../Packages/AppTelemetry/README.md#decisions).
- **The person:** a report has no user ID, no ID of the install or the device,
  and no IP address, and Sentry drops the city, region, and country it derives
  from the sender's connection. Sentry gets no session when someone opens the
  app.

On 2026-12-22, a temporary Release build that reported from the Simulator sent
an error, a feedback message, and two crashes with a food's name in their text.
Sentry received all four without the name, which the device's own crash file did
hold.

**Send Problem Reports,** a switch in the Food screen's More menu, turns off
everything above, since Apple's
[guideline 5.1.1(ii)](https://developer.apple.com/app-store/review/guidelines/#5.1.1)
wants an easy way to withdraw consent. It is also on the screen that replaces
the Food screen when the food can't be opened or updated, since the app reports
that at each launch and each Try Again. The owner decided on 2026-12-23 that it
is on by default and that the app doesn't ask at first launch, unless App Review
wants it to.

- **Off:** Sentry still runs, to send feedback, but catches no crashes or hangs,
  takes no reports from MetricKit, and gathers no breadcrumbs. Feedback then
  carries only its message and details of the app and device.
- **Turning it off:** takes effect at once, through AppTelemetry's
  [report choice](../Packages/AppTelemetry/README.md#decisions). It ends Sentry's
  uploads, deletes all that Sentry kept for reports, but not feedback that waits
  to be sent, and starts Sentry again without its reports. It deletes what is
  left at each launch while the switch is off, too, before Sentry starts.
- **Turning it on again:** takes effect at once too. A report that iOS made of
  the time before then, which it can hand over days later, doesn't go.
- **The choice:** `Application Support/report-choice.json`. While the app can't
  read it, as before a restarted device is first unlocked, reports stay off.

**Send Feedback,** in the same menu, takes a message and sends it as Sentry user
feedback. It attaches no screenshots, which would show the food, and no logs.
The device keeps feedback sent offline until it is back online. A build that
doesn't report shows the form but can't send. Under the message, the form says
that it goes to the developer through Sentry and that AI services may read it,
since Apple's
[guideline 5.1.2(i)](https://developer.apple.com/app-store/review/guidelines/#5.1.2)
wants someone told that before they share personal data. Change those words when
who reads feedback changes, along with the policy.

**The privacy policy,** [`PRIVACY.md`](../PRIVACY.md) on `main`, is linked from
the More menu and the form, since Apple's
[guideline 5.1.1(i)](https://developer.apple.com/app-store/review/guidelines/#5.1.1)
wants it easy to find in the app. No UI test opens it, since they use no
network.

[Sentry triage](sentry-triage.md) says what the reports look like.

## Run tests

`bin/check-ios` runs everything; see
[checks](development-workflow.md#checks). To run PantryDatesKit's tests on the
Mac, by suite or by test:

```sh
swift test --package-path ios/PantryDatesKit --filter ItemStorageTests
```

UI tests launch Pantry Dates Dev with environment settings that only Dev
reads:

| Setting | Effect |
| --- | --- |
| `PANTRYDATES_DATA=fresh` | Starts from no database, as at first launch |
| `PANTRYDATES_DATA=version-1` | Starts from one that version 1.0 left, with made-up food |
| `PANTRYDATES_DATA=broken-version-1` | The same, with a date that makes its update fail |
| `PANTRYDATES_SAMPLE_DRAWINGS=1` | Matches drawings with a made-up model, rather than ask Apple Intelligence |
| `PANTRYDATES_FAKE_FEEDBACK=1` | Has Send Feedback accept a message and drop it |
| `PANTRYDATES_ANIMATIONS=0` | Keeps UIKit's animations off, so none can [leave XCTest waiting](#animations-in-ui-tests) |

Each value of `PANTRYDATES_DATA` here also turns problem reports back on.

In the Simulator, name the target and suite with `-only-testing`, with `udid`
set as in [run the Dev app](#run-the-dev-app):

```sh
env -u SDKROOT xcodebuild test -project ios/PantryDates.xcodeproj \
  -scheme PantryDates -destination "platform=iOS Simulator,id=$udid" \
  -derivedDataPath .build/xcode/dev -parallel-testing-enabled NO \
  -only-testing:PantryDatesUITests/ItemTests
```

### Animations in UI tests

Before and after each step, XCTest waits up to 60 seconds for the animations
that UIKit gives Core Animation to end. Core Animation can report one starting
twice and stopping once, a
[lost animation stop](https://github.com/jubishop/groceries/blob/main/docs/ios-app.md#toolchain-notes),
and then every later step in that launch waits a minute or two and logs "App
animations complete notification not received".

`PANTRYDATES_ANIMATIONS=0` leaves Core Animation none to report.
`UIView.setAnimationsEnabled(false)` alone doesn't: UIKit turns animations back
on while it moves a sheet for the keyboard, as it does the food form on an iPad.
So `UIView.turnAnimationsOff()` also has UIKit ignore every later call to that
setter. On 2026-12-23, in launches on an iPad that kept raising the keyboard in
the form and its Drawings screen, 2 of 9 stalled before that change, and none of
17 after it, when Core Animation reported no start at all.

It doesn't cover:

- **UIKit's own starts and stops:** XCTest still counts the few that UIKit
  reports itself as it handles a touch. Core Animation has no part in them, and
  each stop came within 0.1 seconds.
- **What XCTest never waits for:** SwiftUI's own animations and a text field's
  blinking caret still run.
- **A test launched with `animates: true`:** it needs UIKit's animations, so it
  can still stall.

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
