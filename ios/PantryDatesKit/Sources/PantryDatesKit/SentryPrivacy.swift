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
}
