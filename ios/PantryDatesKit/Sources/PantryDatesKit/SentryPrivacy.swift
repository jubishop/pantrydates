// Copyright Justin Bishop, 2026

import Sentry

// Keeps the food's names and notes that are on screen out of what the Sentry SDK gathers itself.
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

  // The mechanisms of the exceptions whose text the SDK and iOS write from measurements alone: hangs,
  // terminations, and MetricKit's diagnostics.
  private static let measuredMechanisms: Set<String> = [
    "AppHang", "watchdog_termination", "MXCrashDiagnostic", "mx_app_launch_diagnostic",
    "mx_cpu_exception", "mx_disk_write_exception", "mx_hang_diagnostic", "mx_memory_exception",
  ]

  // A crash goes with its type, signal, and stacks, but none of its text. An exception's reason and
  // user info can describe what is on screen, and Sentry puts strings it finds in memory near a
  // crash in the reason's place. The app's own failures have no mechanism, and hold no such text.
  static func scrub(_ event: Event) -> Event? {
    for exception in event.exceptions ?? [] {
      guard let mechanism = exception.mechanism, !measuredMechanisms.contains(mechanism.type) else {
        continue
      }
      exception.value = nil
      mechanism.desc = nil
      mechanism.data = nil
    }
    event.context?["user info"] = nil
    return event
  }
}
