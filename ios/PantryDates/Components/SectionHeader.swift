// Copyright Justin Bishop, 2026

import SwiftUI

// A list section's title. The system's own headers are gray, whose contrast is too low.
struct SectionHeader: View {
  let title: String

  init(_ title: String) {
    self.title = title
  }

  var body: some View {
    Text(title)
      .font(.headline)
      .foregroundStyle(Color.primary)
  }
}
