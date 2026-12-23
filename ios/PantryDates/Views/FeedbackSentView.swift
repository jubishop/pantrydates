// Copyright Justin Bishop, 2026

import SwiftUI

// The form's thanks. A scroll view rather than ContentUnavailableView, which clips its text at the
// largest Dynamic Type sizes, centered while it fits.
struct FeedbackSentView: View {
  var body: some View {
    GeometryReader { proxy in
      ScrollView {
        VStack(spacing: 12) {
          Image(systemName: "checkmark.circle")
            .font(.largeTitle)
            .foregroundStyle(.tint)
            .accessibilityHidden(true)
          Text("Thanks for Your Feedback")
            .font(.title2.bold())
          Text("It's on its way, or goes once this device is back online.")
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
      }
    }
  }
}
