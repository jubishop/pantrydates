// Copyright Justin Bishop, 2026

import XCTest

extension XCUIApplication {
  // Audits the screen for contrast, clipped text, hit regions, and Dynamic
  // Type, one check at a time: in the iOS 27 Simulator, Screenr's audits of
  // several checks at once sometimes never finished while another Simulator
  // ran tests, and audits of one check each always did. Use it in place of
  // `performAccessibilityAudit(for:_:)`. It passes over what those checks get
  // wrong:
  //
  // - The contrast of disabled controls, such as a Save button with nothing
  //   to save, whose dimming is the system's and which WCAG exempts.
  // - The contrast and Dynamic Type of what is under the keyboard or past the
  //   bottom of an iPad's sheet, which it misreads or loses there.
  // - The Dynamic Type of an iPad's two tabs, which the system keeps at one
  //   size. It names no element for them.
  // - The Dynamic Type of the texts `pushedOff` names. The check enlarges the
  //   screen's text and fails any that it no longer finds, as when what is
  //   above pushes it off the screen. It calls such a text's sizes partially
  //   unsupported, and a fixed size unsupported, which fails even here.
  //
  // Each issue it reports goes to the test's log with its element, since the
  // failure names only the check.
  @MainActor
  func performPantryDatesAudit(pushedOff: Set<String> = []) throws {
    let checks: [XCUIAccessibilityAuditType] = [.hitRegion, .contrast, .textClipped, .dynamicType]
    // The list of a sheet comes before those behind it.
    let bottom = [collectionViews.firstMatch, keyboards.firstMatch].filter(\.exists)
      .map { $0.elementType == .keyboard ? $0.frame.minY : $0.frame.maxY }.min()
    var unnamedTabs = UIDevice.current.userInterfaceIdiom == .pad ? 2 : 0
    for check in checks {
      try performAccessibilityAudit(for: check) { issue in
        if let element = issue.element {
          let isHidden = element.frame.maxY > bottom ?? .infinity
          switch issue.auditType {
          case .contrast where isHidden || !element.isEnabled:
            return true
          case .dynamicType
          where (isHidden || pushedOff.contains(element.label))
            && issue.compactDescription.contains("partially unsupported"):
            return true
          default:
            break
          }
        } else if issue.auditType == .dynamicType, unnamedTabs > 0,
          issue.detailedDescription.hasSuffix("this UILabel")
        {
          unnamedTabs -= 1
          return true
        }
        print(
          "Audit issue: \(issue.compactDescription). \(issue.detailedDescription) Element: "
            + (issue.element?.debugDescription ?? "none")
        )
        return false
      }
    }
  }
}
