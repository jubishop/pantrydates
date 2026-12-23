// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// Says why the food didn't open, with another try and a way to tell the developer.
struct LaunchFailedView: View {
  let problem: LaunchModel.Problem
  let tryAgain: () -> Void
  @Environment(\.feedbackSender) private var feedbackSender
  // The feedback form's model while its sheet shows.
  @State private var feedback: FeedbackModel?

  var body: some View {
    MessageView(
      title: problem.title,
      systemImage: "exclamationmark.triangle",
      text: problem.explanation
    ) {
      VStack(spacing: 12) {
        Button("Try Again", action: tryAgain)
        Button("Send Feedback") { feedback = FeedbackModel(sender: feedbackSender) }
        Text(problem.detail)
          .font(.footnote)
          .foregroundStyle(.muted)
      }
      .buttonStyle(.bordered)
      .controlSize(.large)
    }
    .sheet(item: $feedback) { FeedbackView(model: $0) }
  }
}
