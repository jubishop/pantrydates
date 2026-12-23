// Copyright Justin Bishop, 2026

import SwiftUI

// Text colors that keep a 4.5:1 contrast at small sizes in light and dark mode, which the system's
// secondary label, red, and orange fall short of. The first two match Groceries' and Screenr's.
extension ShapeStyle where Self == Color {
  // De-emphasized text, such as a section's footer.
  static var muted: Color { Color(uiColor: .label).opacity(0.7) }

  // Errors, destructive actions, and food that expired.
  static var danger: Color {
    Color(
      uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
          ? UIColor(red: 1, green: 0.63, blue: 0.6, alpha: 1)
          : UIColor(red: 0.72, green: 0.09, blue: 0.09, alpha: 1)
      }
    )
  }

  // Food that expires soon, and flags.
  static var warning: Color {
    Color(
      uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
          ? UIColor(red: 1, green: 0.76, blue: 0.4, alpha: 1)
          : UIColor(red: 0.58, green: 0.31, blue: 0, alpha: 1)
      }
    )
  }
}
