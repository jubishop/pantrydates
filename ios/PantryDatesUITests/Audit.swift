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
  // - The contrast and Dynamic Type of what is under the keyboard, which it
  //   misreads or loses there.
  // - The Dynamic Type of the texts `pushedOff` names. The check enlarges the
  //   screen's text and fails any that it no longer finds, as when what is
  //   above pushes it off the screen. It calls such a text's sizes partially
  //   unsupported, and a fixed size unsupported, which fails even here.
  // - Clipped text that a second run of that check doesn't find. The check lays
  //   the screen out at every text size, and its first run can measure one of
  //   the last rows with its old text in its new, narrower frame, which looks
  //   clipped. Such an issue often names no element.
  //
  // Each issue it reports goes to the test's log with its element, since the
  // failure names only the check.
  @MainActor
  func performPantryDatesAudit(pushedOff: Set<String> = []) throws {
    let checks: [XCUIAccessibilityAuditType] = [.hitRegion, .contrast, .textClipped, .dynamicType]
    let keyboard = keyboards.firstMatch
    let keyboardTop = keyboard.exists ? keyboard.frame.minY : .infinity
    for check in checks {
      if check == .textClipped, try !findsIssue(for: check) { continue }
      try performAccessibilityAudit(for: check) { issue in
        if let element = issue.element {
          let isHidden = element.frame.maxY > keyboardTop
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
        }
        print(
          "Audit issue: \(issue.compactDescription). \(issue.detailedDescription) Element: "
            + (issue.element?.debugDescription ?? "none")
        )
        return false
      }
    }
  }

  @MainActor
  private func findsIssue(for check: XCUIAccessibilityAuditType) throws -> Bool {
    var found = false
    try performAccessibilityAudit(for: check) { _ in
      found = true
      return true
    }
    return found
  }
}
