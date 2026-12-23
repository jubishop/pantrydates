// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

extension EnvironmentValues {
  // The day it is, which RootView keeps up with, so what a list says about a date never lags.
  @Entry var today: CalendarDay = .today
  // Nil in a build that doesn't report, whose feedback form can't send.
  @Entry var feedbackSender: (any FeedbackSender)?
}
