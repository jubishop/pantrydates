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
App Store Connect website.

Those answers and [the privacy policy](../PRIVACY.md) describe version 1.0,
which collects no data. Later builds
[report to Sentry](../docs/ios-app.md#sentry-and-feedback), so both change when
2.0 is submitted; see the App Store item under
[releasing the app](../docs/development-workflow.md#releasing-the-app).

## Screenshots

The listing has one screenshot in each of two slots. Replacements are RGB PNGs
without alpha:

- 1284x2778 for the 6.5-inch iPhone slot (`APP_IPHONE_65`).
- 2064x2752 for the 13-inch iPad slot (`APP_IPAD_PRO_3GEN_129`).
