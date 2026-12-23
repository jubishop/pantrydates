// Copyright Justin Bishop, 2026

import ClipArt
import SwiftUI

// A food in either list: its drawing, name, and note, whether it is flagged, and what `status` says
// of its date. VoiceOver reads it as one element, named for the food.
struct FoodRow<Status: View>: View {
  let drawing: ClipArtCatalog.Drawing
  let name: String
  let note: String
  let isFlagged: Bool
  let statusText: String
  @ViewBuilder let status: Status
  @ScaledMetric(relativeTo: .body) private var side = DrawingView.rowSide

  var body: some View {
    HStack(spacing: 12) {
      // It grows with the text until it would crowd it.
      DrawingView(drawing: drawing, side: min(side, 72))
      VStack(alignment: .leading, spacing: 2) {
        Text(name)
          // The system turns the selected row's primary text white, for its own background.
          .foregroundStyle(Color(uiColor: .label))
        if !note.isEmpty {
          Text(note)
            .font(.subheadline)
            .foregroundStyle(.muted)
        }
        status
          .font(.subheadline)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      if isFlagged {
        Image(systemName: "flag.fill")
          .foregroundStyle(.warning)
          .imageScale(.small)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(name)
    .accessibilityValue(
      [statusText, isFlagged ? "Flagged" : "", note].filter { !$0.isEmpty }.joined(separator: ". ")
    )
  }
}
