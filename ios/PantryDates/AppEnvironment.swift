// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// What the app's views use beside the database, which PantryDatesApp sets at launch.
extension EnvironmentValues {
  @Entry var failureReporter: any FailureReporter = FailureLog()
  @Entry var iconSuggester: any IconSuggester = OnDeviceIconSuggester()
  // Nil in a build that doesn't report, whose feedback form can't send.
  @Entry var feedbackSender: (any FeedbackSender)?
}
