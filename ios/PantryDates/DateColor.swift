// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

func dateColor(for date: Date) -> Color {
  if isExpired(date) {
    return .red
  } else if isExpiringSoon(date) {
    return .yellow
  } else {
    return .secondary
  }
}
