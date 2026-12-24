---
status: current
---

# Sentry triage

What the `analyze-sentry-issue` and `analyze-sentry-feedback` skills need to
know about Pantry Dates beyond the `ios-app` bundle's
[Sentry intake and triage](../.agents/scripts/sentry-cli/README.md).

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
type, signal, stacks, and breadcrumbs.

From MetricKit, the app sends only hang, CPU, and disk write events. They attach
iOS's raw diagnostic, which `summarize_metrickit_diagnostic.py` reads, from the
first build after 1.0.1 (25) on.

`PickDrawingFailure` is Apple's model failing, and the app tries that food again
when it is next active. While drawing the food it has, the app reports one such
failure each time it becomes active. A name the model declines isn't a failure.
Nor is `FoundationModels.LanguageModelError 1`, the model having had too many
requests, unless it outlasts all of `FoodIllustrator`'s waits, about 8 minutes in
a row. Builds up to 2.0 (27) reported it each time.

`UpdateDatabaseFailure` means someone's food couldn't move to the current
schema. They see why instead of their food, which stays as it was.

## Feedback

The app sends the message and breadcrumbs from before it, including screens and
taps without their titles and labels, and moves to and from the foreground. From
someone who turned
[Send Problem Reports](ios-app.md#sentry-and-feedback) off, it comes without
breadcrumbs. It never sends screenshots, logs, or anything that says who wrote,
so their absence is no defect. The message can hold food names and notes, which
stay out of GitHub. Delete feedback only for a
[deletion request](feedback-deletion-requests.md) that the owner approved.
