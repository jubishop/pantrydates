// Copyright Justin Bishop, 2026

import SwiftUI
import Testing

@testable import PantryDates

// Every text color keeps a 4.5:1 contrast on everything the app puts text on, in light and dark
// mode. A UI test can't count on dark mode: a new iOS 27 Simulator ignores it until a restart.
@MainActor
struct TextColorTests {
  @Test(arguments: [UIUserInterfaceStyle.light, .dark], [UIUserInterfaceLevel.base, .elevated])
  func keepsItsContrast(style: UIUserInterfaceStyle, level: UIUserInterfaceLevel) throws {
    let traits = UITraitCollection {
      $0.userInterfaceStyle = style
      $0.userInterfaceLevel = level
    }
    let texts: [String: Color] = [
      "muted": .muted, "danger": .danger, "warning": .warning, "accent": .accentColor,
    ]
    let backgrounds: [String: Color] = [
      "screen": Color(uiColor: .systemBackground),
      "grouped": Color(uiColor: .systemGroupedBackground),
      "row": .row,
      "selected row": .selectedRow,
    ]
    for (background, behind) in backgrounds {
      let back = RGB(behind, traits)
      for (text, color) in texts {
        let ratio = RGB(color, traits, over: back).contrast(with: back)
        #expect(ratio >= 4.5, "\(text) on \(background) is \(ratio)")
      }
    }
  }

  @Test func measuresContrast() {
    let traits = UITraitCollection(userInterfaceStyle: .light)
    let white = RGB(.white, traits)
    #expect(abs(RGB(.black, traits).contrast(with: white) - 21) < 0.01)
    #expect(abs(RGB(.black.opacity(0), traits, over: white).contrast(with: white) - 1) < 0.01)
  }
}

// A color as a screen shows it, over what is behind it.
@MainActor
private struct RGB {
  let channels: [CGFloat]

  init(_ color: Color, _ traits: UITraitCollection, over back: RGB? = nil) {
    var (red, green, blue, alpha): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
    unsafe UIColor(color).resolvedColor(with: traits)
      .getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    let behind = back?.channels ?? [0, 0, 0]
    channels = zip([red, green, blue], behind).map { $0 * alpha + $1 * (1 - alpha) }
  }

  // WCAG's contrast ratio.
  func contrast(with other: RGB) -> CGFloat {
    let (one, two) = (luminance, other.luminance)
    return (max(one, two) + 0.05) / (min(one, two) + 0.05)
  }

  private var luminance: CGFloat {
    let linear = channels.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
  }
}
