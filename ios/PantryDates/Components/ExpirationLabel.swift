// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// Says when food expires in words, with a symbol and color that stand out more the closer it is.
struct ExpirationLabel: View {
  let text: String
  let urgency: Expiration.Urgency

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 4) {
      if let symbol {
        Image(systemName: symbol)
          .imageScale(.small)
          .accessibilityHidden(true)
      }
      Text(text)
        .fontWeight(isUrgent ? .semibold : .regular)
    }
    .foregroundStyle(color)
  }

  private var isUrgent: Bool { urgency == .expired || urgency == .today }

  private var symbol: String? {
    switch urgency {
    case .expired, .today: "exclamationmark.circle.fill"
    case .soon: "clock"
    case .later, .undated: nil
    }
  }

  private var color: Color {
    switch urgency {
    case .expired, .today: .danger
    case .soon: .warning
    case .later, .undated: .muted
    }
  }
}
