// Copyright Justin Bishop, 2026

import ClipArt
import Foundation
import Testing
import UIKit

@testable import PantryDates

@MainActor
struct ClipArtTests {
  // iOS draws an SVG only from a compiled asset catalog, which the app's build makes.
  @Test func theBuiltAppHasEveryDrawing() throws {
    let catalog = try ClipArtCatalog(
      contentsOf: Bundle.clipArt.bundleURL.appending(path: "catalog.json")
    )
    let drawings = catalog.categories.flatMap(\.drawings) + [catalog.fallback]
    #expect(drawings.count > 300)
    for drawing in drawings {
      let image = UIImage(named: drawing.key, in: .clipArt, with: nil)
      #expect(image != nil, "\(drawing.key)")
    }
  }
}
