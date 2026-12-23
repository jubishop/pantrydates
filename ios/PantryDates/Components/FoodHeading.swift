// Copyright Justin Bishop, 2026

import ClipArt
import PantryDatesKit
import SwiftUI

// What a details screen starts with: the food's drawing, large, with its name, its place, and
// whether it is flagged.
struct FoodHeading: View {
  let drawing: ClipArtCatalog.Drawing
  let name: String
  let place: Place
  let isFlagged: Bool

  var body: some View {
    VStack(spacing: 8) {
      DrawingView(drawing: drawing, side: 112)
      Text(name)
        .font(.title2.bold())
        .accessibilityAddTraits(.isHeader)
      Text(isFlagged ? "\(place.name), flagged" : place.name)
        .foregroundStyle(.muted)
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity)
    .padding(.vertical, 8)
  }
}
