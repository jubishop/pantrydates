// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// Says why the food didn't open, with another try and a way to tell the developer. It takes the
// place of the Food screen, so it also has the switch that turns reports of the failure off.
struct LaunchFailedView: View {
  let problem: LaunchModel.Problem
  let tryAgain: () -> Void
  @Environment(\.feedbackSender) private var feedbackSender
  @Environment(ProblemReportsModel.self) private var problemReports
  // The feedback form's model while its sheet shows.
  @State private var feedback: FeedbackModel?

  var body: some View {
    @Bindable var problemReports = problemReports
    MessageView(
      title: problem.title,
      systemImage: "exclamationmark.triangle",
      text: problem.explanation
    ) {
      VStack(spacing: 12) {
        Button("Try Again", action: tryAgain)
        Button("Send Feedback") { feedback = FeedbackModel(sender: feedbackSender) }
        ProblemReportsToggle(model: problemReports)
          .labelStyle(.titleOnly)
          .multilineTextAlignment(.leading)
          .frame(maxWidth: 280, minHeight: 44)
        Text(problem.detail)
          .font(.footnote)
          .foregroundStyle(.muted)
      }
      .buttonStyle(.bordered)
      .controlSize(.large)
    }
    .sheet(item: $feedback) { FeedbackView(model: $0) }
    .problemAlert($problemReports.problem)
  }
}
