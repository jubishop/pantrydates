// Copyright Justin Bishop, 2026

import XCTest

// The links to the privacy policy. None opens it, since UI tests use no network.
final class PrivacyPolicyTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testLinksFromTheMoreMenu() throws {
    let app = XCUIApplication.pantryDates()
    app.navigationBars["Food"].buttons["More"].tap()
    XCTAssertTrue(app.buttons["Privacy Policy"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.buttons["Privacy Policy"].isHittable)
    try app.performPantryDatesAudit()
  }

  // Someone writing feedback sees who gets it, and the policy, before sending it.
  @MainActor
  func testSaysWhoGetsFeedbackBeforeSending() throws {
    let app = XCUIApplication.pantryDates()
    app.navigationBars["Food"].buttons["More"].tap()
    app.buttons["Send Feedback"].tap()
    let bar = app.navigationBars["Send Feedback"]
    XCTAssertTrue(bar.waitForExistence(timeout: 10))
    let message = app.textFields["Your Feedback"]
    message.tap()
    message.typeText("Dates are hard to change")
    XCTAssertTrue(bar.buttons["Send"].isEnabled)
    let recipients = app.staticTexts
      .matching(
        NSPredicate(format: "label CONTAINS 'the developer through Sentry' AND label CONTAINS 'AI'")
      )
      .firstMatch
    XCTAssertTrue(recipients.exists)
    XCTAssertTrue(recipients.isHittable, "What it says is under the keyboard")
    let policy = app.links["Privacy Policy"]
    XCTAssertTrue(policy.isHittable)
    XCTAssertGreaterThanOrEqual(policy.frame.height, 44)
    XCTAssertTrue(message.exists, "The field keeps its name once it has text")
    try app.performPantryDatesAudit()
  }
}
