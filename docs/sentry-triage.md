---
status: current
---

# Sentry triage

What the `analyze-sentry-issue` and `analyze-sentry-feedback` skills need to
know about Pantry Dates beyond the `ios-app` bundle's
[Sentry intake and triage](../.agents/scripts/sentry-cli/README.md), and the
records it reports to.

## Releases and commits

An event carries its build's full commit SHA in the `git-commit-hash` tag, with
the release `com.artisanalsoftware.pantrydates@<version>+<build>`, whose commit
`bin/testflight` tags `v<version>b<build>`. Debug builds and the Simulator
never report, and neither does version 1.0, build 23, which has no Sentry.

## Reports

The app reports through
[AppTelemetry](../Packages/AppTelemetry/README.md#decisions). Beside crashes,
fatal hangs, and MetricKit's diagnostics, it sends each of its own failures: the
exception's type names what the app was doing, such as `SaveItemFailure`, from
`AppFailure` in PantryDatesKit, and its value is the error's domain and code,
such as `GRDB.DatabaseError 13`. Each pair makes one Sentry issue. An event's
only stack trace is of the code that reported the error, not of where the error
arose.

A crash comes with no reason, by design, since the reason could name someone's
food; see [Sentry and feedback](ios-app.md#sentry-and-feedback). Work from its
type, signal, stacks, and breadcrumbs. MetricKit's hang, CPU, and disk write
events attach iOS's raw diagnostic, which `summarize_metrickit_diagnostic.py`
reads, from the first build after 1.0.1 (25) on.

`PickDrawingFailure` is Apple's model failing, as when it is busy, and the app
tries that food again when it is next active. While drawing the food it has, the
app reports one such failure each time it becomes active. A name the model
declines isn't a failure.

`UpdateDatabaseFailure` means someone's food couldn't move to the current
schema. They see why instead of their food, which stays as it was.

## Feedback

The app sends the message and breadcrumbs from before it, including screens and
taps without their titles and labels, and moves to and from the foreground. It
never sends screenshots, logs, or anything that says who wrote, so their absence
is no defect.

Sentry's AI spam detection is off and must stay off, as the bundle's
[setup](../.agents/scripts/sentry-cli/README.md#setup) explains.

## Privacy

Beyond the skills' shared rules, keep food names and notes out of GitHub and
committed files. The app leaves them out of what it sends, but someone's
feedback can hold them.

## Records

In Sentry organization `artisanal-software`, under team `artisanal-software`,
with data scrubbing and IP address scrubbing on, all created on 2026-12-22:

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
