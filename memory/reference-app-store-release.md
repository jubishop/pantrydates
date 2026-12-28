---
name: "reference-app-store-release"
description: "App Store Release: project context and operating guidance."
type: "reference"
---

# App Store Release

Identifiers, API access, and listing constraints for releasing Pantry Dates.

## Identifiers

- App name in App Store Connect: `Pantry Dates`
- Bundle ID: `com.artisanalsoftware.pantrydates`
- App Store app ID: `6758566877`
- SKU: `com.artisanalsoftware.pantrydates`
- Support URL: `https://github.com/jubishop/pantrydates/issues`
- Privacy Policy URL: `https://github.com/jubishop/pantrydates/blob/main/PRIVACY.md`

## Released State

On 2026-12-28, version 1.0, build 23, was still the live one. Version 2.2,
build 31, waited for App Review, to release after approval. It took the place
of 2.0 and 2.1, which never went live, and #12 tracks confirming that 2.2 goes
live. `bin/appstore --status` reads the current state from App Store Connect;
the project itself always builds build 1.

Build 23 came from commit `581ba74c50e14c2e4fcf405adc357724b8d24158`, which the
tag `v1.0b23` marks for `bin/testflight`.

## App Store Connect API

The App Store Connect API key is stored outside the repo:

- Env file: `~/.env`
- Private key: `~/.appstoreconnect/private_keys/AuthKey_A9CMX47R79.p8`
- Key ID: `A9CMX47R79`
- Issuer ID: `9e67e4e3-0208-4437-a158-b218c77edea5`

The env file defines `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_KEY_PATH` so
PodHaven and PantryDates can share them. They are plain assignments, so load
them with `set -a; . ~/.env; set +a` in a POSIX shell. Do not print or commit
the `.p8` contents.

## App Privacy

App Privacy data-usage details could not be written with the App Store Connect
API key. Fastlane's App Privacy action uses private App Store Connect web APIs
that are not available through the official API key path, so change them in the
App Store Connect website, where they take effect at once.

Version 1.0 collected nothing. For 2.0, the owner decided on 2026-12-23 to
declare four of Apple's
[data types](https://developer.apple.com/app-store/app-privacy-details/), each
not linked to the person and not used for tracking. Each is used for App
Functionality only. The answers were published that day, so the 1.0 listing
shows them too:

| Data type | What the app sends |
| --- | --- |
| Crash Data | Crashes, as their type, signal, and stacks, and that iOS closed the app, such as for its memory use |
| Performance Data | Hang, CPU, and disk write reports |
| Other Diagnostic Data | The app's own failures, and the device details and trail of screens and taps, without their text, on every report |
| Customer Support | The message in Send Feedback |

- **App Functionality:** Apple's definition includes minimizing crashes,
  improving performance, and customer support. Nothing uses the data to study
  what people do, so Analytics doesn't apply.
- **Not linked:** reports have no name, email, account, IP address, or ID for
  the person, install, or device. A Sentry session would hold an install ID and
  count app launches, which Apple lists as Product Interaction, so turning
  sessions on, or setting a user ID, changes these answers.
- **Send Problem Reports:** the switch that turns reports off changes none of
  these answers. Reports are on by default, and Apple lets a type go undeclared
  only when, among other conditions, someone provides it in the app each time.

[The privacy policy](../PRIVACY.md) says the same. When
[what the app reports](../docs/ios-app.md#sentry-and-feedback) changes, update
both.

Apple's [guideline 5.1.1](https://developer.apple.com/app-store/review/guidelines/#5.1.1)
also has the policy say who else handles the data, how long it is kept, and how
to have it deleted. So the policy changes too when one of these does:

- **The switch:** the policy says where Send Problem Reports is, what turning it
  off stops and deletes, and what feedback still carries.
- **Retention:** Sentry keeps errors, feedback, and attachments for 30 days on
  its free Developer plan, which the organization had on 2026-12-23, and 90 on
  its paid ones. Even on the free plan, though, it keeps the feedback item, with
  its message, for about 90. The policy says up to 90, which covers both, and 14
  more in backups, as [Sentry says](https://sentry.io/security/).
- **Triage:** `bin/snissue` and `bin/snfeedback` have Claude Code read reports
  and feedback, and the findings go in this public repository's issues,
  paraphrased.
- **Sentry's AI:** it labels each feedback message as it arrives, unless the
  organization hides AI features, which on 2026-12-23 it didn't. The
  organization's other AI and data-sharing consents, which are off, don't stop
  it.
- **Deletion:** the policy promises to delete someone's feedback from the Sentry
  account when they ask, and says that Sentry's own storage can keep it longer,
  as [Feedback deletion requests](../docs/feedback-deletion-requests.md)
  describes.
- **Early test builds:** the policy says that 1.0.1 (24) and (25), from before
  #22 and #34, also send app launches, an install ID, and a device hash, and can
  send text in a crash's registers. They also lack the switch, from #38.

## Screenshots

The 2.2 listing has five iPhone screenshots and one iPad one, all of made-up
food. The iPad one shows the Food tab in the layout that iPads share with the
iPhone since 2.2. One is enough, and
[Apple needs it](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
for as long as [the build runs on iPads](../docs/ios-app.md).

Replacements are RGB PNGs without alpha, which these Simulators take at the
right size:

- 1284x2778 for the 6.5-inch iPhone slot (`APP_IPHONE_65`), from an iPhone 14
  Plus.
- 2064x2752 for the 13-inch iPad slot (`APP_IPAD_PRO_3GEN_129`), from an iPad
  Pro 13-inch (M5).

Take them from the Release build, since an iPad's status bar names the app, and
Dev's name is different. On the iPad, a UI test's tap leaves a focus ring on the
selected row until another field takes the focus. When that raises the keyboard,
hiding it leaves a gray band under the list, which going to the Home Screen and
back clears.
