// Copyright Justin Bishop, 2026

import SwiftUI

// A message in place of a screen's content, such as that a list is empty. It scrolls, where
// ContentUnavailableView clips its text at the largest Dynamic Type sizes, and is centered while it
// fits.
struct MessageView<Actions: View>: View {
  let title: String
  let systemImage: String
  let text: String
  @ViewBuilder let actions: Actions

  var body: some View {
    GeometryReader { proxy in
      ScrollView {
        VStack(spacing: 12) {
          Image(systemName: systemImage)
            .font(.largeTitle)
            .foregroundStyle(.tint)
            .accessibilityHidden(true)
          Text(title)
            .font(.title2.bold())
            .accessibilityAddTraits(.isHeader)
          Text(text)
          actions
            .padding(.top, 4)
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: 480)
        // The screen's height would otherwise squeeze some of it, such as a switch's label to one line.
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
  }
}

extension MessageView where Actions == EmptyView {
  init(title: String, systemImage: String, text: String) {
    self.init(title: title, systemImage: systemImage, text: text) {}
  }
}
