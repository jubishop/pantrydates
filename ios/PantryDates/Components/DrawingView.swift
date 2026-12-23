// Copyright Justin Bishop, 2026

import ClipArt
import SwiftUI

extension Bundle {
  // ClipArt.bundle, which the Bundle Clip Art build phase makes: the catalog and its drawings.
  static let clipArt: Bundle = {
    guard let url = main.url(forResource: "ClipArt", withExtension: "bundle"),
      let bundle = Bundle(url: url)
    else { fatalError("The build has no clip art") }
    return bundle
  }()
}

// A drawing in a square `side` points wide. It says nothing to VoiceOver, since the food's name
// beside it already does.
struct DrawingView: View {
  // Its size in a list's rows, where the drawings are made to read.
  static let rowSide = 40.0

  let drawing: ClipArtCatalog.Drawing
  var side = rowSide

  var body: some View {
    Image(decorative: drawing.key, bundle: .clipArt)
      .resizable()
      .scaledToFit()
      .frame(width: side, height: side)
  }
}
