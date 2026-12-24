// Copyright Justin Bishop, 2026

import Foundation
import Sentry

// Keeps the food's names and notes that are on screen out of what the Sentry SDK gathers itself, and
// all of that from going once someone turns reports off.
enum SentryPrivacy {
  // The breadcrumb data that can't name a food. Sentry's breadcrumbs of screens and taps also carry
  // titles and labels, which can.
  private static let breadcrumbData: Set<String> = [
    "action", "beingPresented", "charging", "connectivity", "level", "orientation",
    "parentViewController", "position", "reason", "screen", "state",
  ]

  static func scrub(_ breadcrumb: Breadcrumb) -> Breadcrumb? {
    for key in (breadcrumb.data ?? [:]).keys where !breadcrumbData.contains(key) {
      breadcrumb.setData(value: nil, key: key)
    }
    return breadcrumb
  }

  // Turns off everything Sentry reports or gathers by itself. What is left can send feedback. Sentry
  // has no option that stops the logs and metrics an app sends itself, and this app sends none.
  static func keepOnlyFeedback(_ options: Options) {
    options.enableCrashHandler = false
    options.enableAppHangTracking = false
    options.enableWatchdogTerminationTracking = false
    options.enableMetricKit = false
    options.enableAutoBreadcrumbTracking = false
    options.enableSwizzling = false
    options.sendClientReports = false
  }

  // Whether an event may go, which feedback isn't one of.
  static func sends(_ event: Event, _ choice: ReportChoice) -> Bool {
    switch choice {
    case .off: false
    case .on(let since): since ?? .distantPast <= event.timestamp ?? .distantFuture
    }
  }
}
