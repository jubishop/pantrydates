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

App Store Connect showed version `1.0`, build `23`, as `READY_FOR_SALE` on
2026-12-22. It came from commit `581ba74c50e14c2e4fcf405adc357724b8d24158`,
which the tag `v1.0b23` marks for `bin/testflight`. The project always builds
build 1, and `bin/testflight` gives each release its number, so read the
uploaded build numbers from App Store Connect, not the project.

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

Version 1.0 collected nothing. On 2026-12-23 the owner approved changing the
answers for 2.0 to cover crash and performance data and feedback. By Apple's
[data types](https://developer.apple.com/app-store/app-privacy-details/), that
is four, each used for App Functionality only, not linked to the person, and not
used for tracking:

| Data type | What the app sends |
| --- | --- |
| Crash Data | Crashes, as their type, signal, and stacks |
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

[The privacy policy](../PRIVACY.md) says the same. When
[what the app reports](../docs/ios-app.md#sentry-and-feedback) changes, update
both.

## Screenshots

The 2.0 listing has five iPhone and four iPad screenshots, all of made-up food.
Replacements are RGB PNGs without alpha, which these Simulators take at the
right size:

- 1284x2778 for the 6.5-inch iPhone slot (`APP_IPHONE_65`), from an iPhone 14
  Plus.
- 2064x2752 for the 13-inch iPad slot (`APP_IPAD_PRO_3GEN_129`), from an iPad
  Pro 13-inch (M5).

Take them from the Release build, since an iPad's status bar names the app, and
Dev's name is different. On the iPad, a UI test's tap leaves a focus ring on the
selected row until another field takes the focus.
