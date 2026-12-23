// Copyright Justin Bishop, 2026

import PantryDatesKit
import Testing
import UIKit

struct FoodIconTests {
  // The icon picker and the icon suggestions name images in the asset catalog.
  @Test(arguments: FoodIcon.allCases)
  func hasItsImage(_ icon: FoodIcon) {
    #expect(UIImage(named: "FoodIcons/\(icon.rawValue)") != nil)
  }
}
