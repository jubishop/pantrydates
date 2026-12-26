// Copyright Justin Bishop, 2026

import SwiftUI

extension View {
  // Backs a food's row the same beside its details as on its own. The system's own background fills
  // the selected row with the accent color and grays the rest, which the colored dates fade into.
  func foodRowBackground(isSelected: Bool) -> some View {
    listRowBackground(isSelected ? Color.selectedRow : Color.row)
  }
}

extension Color {
  static var row: Color { Color(uiColor: .secondarySystemGroupedBackground) }
  static var selectedRow: Color { row.mix(with: .accentColor, by: 0.15) }
}
