---
status: current
---

# Development workflow

This page records this project's own commands and integrations. Shared rules
are in the [foundation pages](foundation/README.md).

## Setup

```sh
bin/setup
bin/doctor
bin/check --full
```

Setup needs Git, Python 3, and QMD, plus direnv when the project has an
`.envrc`, and checks also need ShellCheck; see
[required tools](foundation/knowledge-search.md#required-tools).
Create `.envrc` only when the project needs environment settings, and review
it before running `direnv allow`; search does not need it.

## Checks

Follow the [check schedule](foundation/engineering-policy.md#checks).
`bin/check --full` runs `bin/check-application`, which on a Mac runs
`bin/check-ios --landing --reuse`, from the
[`ios-app` bundle](ios-app/README.md). That checks the Swift formatting, runs
PantryDatesKit's tests on the Mac, builds the Release app, and runs the test
plan on an iPhone Simulator: its package and hosted tests, and the UI tests of
the screens a change touches. It fails on any warning, and skips all of it when
the same files passed in the last 7 days.

[`ios/ui-tests.json`](../ios/ui-tests.json) maps each UI test class to the files
it tests most directly, as [landing checks](ios-app/README.md#landing-checks)
describes. A new class needs its entry there. `bin/check-ios` alone runs every
UI test, as each [release](#releasing-the-app) does first.

- **Push gate:** `bin/pre-push-application` refuses a push that changes the
  app, or the settings its check reads, without a recorded pass.
- **Second Mac:** `git config pantrydates.testHost mac-mini` runs the checks on
  the Mac mini, and `bin/check-ios --here` keeps them on this one.
- **Hosted CI:** [the workflow](../.github/workflows/check.yml) runs
  `bin/check --full` on Linux, where it has only the foundation checks, since
  testing in a Simulator would take a hosted Mac far longer. The push gate
  covers the app.

Full CI success must be checked for the delivered revision; a local pass does
not establish a remote result. On 2026-10-14 the owner reverted this project's
local-check fallback for Actions quota or rate limits. That project
rule takes precedence over the foundation's Hosted CI exception; the reason was
not recorded.

## Runtime and toolchain versions

The app targets iOS 27 or later, set by `IPHONEOS_DEPLOYMENT_TARGET` in
`ios/Config/Base.xcconfig`, and its checks need macOS 27 with Xcode 27 or
later. GRDB is pinned to an exact release in `ios/PantryDatesKit/Package.swift`,
so move it to each new release deliberately. CI installs the latest stable
Python. Follow the
[version policy](foundation/engineering-policy.md#runtime-and-toolchain-versions).

## Releasing the app

Pushes do not release. `bin/testflight`, from the
[`ios-app` bundle](ios-app/README.md#releases), releases the app to the internal
TestFlight group "Friends and Family" from a clean checkout of `origin/main`.
It checks the commit with `bin/check-ios --reuse`, archives the Release app with
the next build number, uploads its debug files to Sentry and the build to App
Store Connect, tags the commit `v<version>b<build>`, creates its GitHub
release, and waits until the group can install the build. Its `--help` gives
every step and what it needs.

- **Group:** never release to the external group "Everyone".
- **Version:** `bin/version` prints the marketing version, or changes it in a
  commit it pushes to `main`. A TestFlight version has three parts, so the App
  Store's 1.0 was followed by 1.0.1. `bin/testflight` makes that move the same
  way when the version is still the App Store's. When releases must not
  commit, first set the version in a pull request that edits
  `ios/Config/Version.xcconfig`: 1.0.1 for `bin/testflight`, or the App Store
  version, such as 2.0, for `bin/appstore --release 2.0`, which takes the
  version `main` already has. Release to TestFlight before that second pull
  request merges, since from 2.0 `bin/testflight` would commit a move to
  2.0.1.
- **App Store:** `bin/appstore` submits a build of its own, not a TestFlight
  one. By default it moves the version to the next minor one, such as from
  1.0.1 to 1.1, in a commit it pushes to `main`, then archives, uploads, and
  submits a fresh build. Its `--help` says how to choose another version, such
  as 2.0; see also the
  [App Store release notes](../memory/reference-app-store-release.md). The
  [privacy policy](../PRIVACY.md) and the
  [App Privacy answers](../memory/reference-app-store-release.md#app-privacy)
  describe [what the app reports](ios-app.md#sentry-and-feedback), so a change
  to that updates both before it goes to the App Store.

Nonfunctional changes need no release. Follow the
[deployment policy](foundation/engineering-policy.md#deployment-decisions).

## Sentry intake and triage

The bundle's [Sentry intake](../.agents/scripts/sentry-cli/README.md) files a
GitHub issue each morning for each new Sentry error or feedback item, and
`bin/snissue` and `bin/snfeedback` start their triage, which
[Sentry triage](sentry-triage.md) informs.

Their Sentry records, all created on 2026-12-22, are in organization
`artisanal-software`, under team `artisanal-software`. The project has data
scrubbing and IP address scrubbing on, and AI spam detection off, which must
stay off, as the bundle's [setup](../.agents/scripts/sentry-cli/README.md#setup)
explains.

| Record | Purpose |
| --- | --- |
| Project `pantrydates-ios` (Apple iOS), ID `4512648916697088` | Crashes, errors, and feedback; its DSN is public, since every Release build contains it |
| Internal integration "pantrydates GitHub Sentry intake", slug `pantrydates-github-sentry-intake-dde31b`, with `org:read`, `project:read`, `event:read`, and `event:write` | Its token, ID `11217121`, is the `SENTRY_AUTH_TOKEN` secret of this repository's GitHub `sentry` environment, which accepts only `main`, for the daily intake |

Sentry mints an integration's tokens only for a signed-in session, so this one
came from the owner's signed-in Safari, through Sentry's
`POST /api/0/sentry-apps/<slug>/api-tokens/`; the API, with the owner's user
token, created the integration. To replace the token, mint a new one the same
way, store it with `gh secret set SENTRY_AUTH_TOKEN --env sentry`, and delete
the old one.

## Project Starter

`.project-starter.json` records the installed Project Starter release and the
hashes of its managed files. Update them with Project Starter's `bin/sync`,
and record any intentional local change as an override with its reason.
