// Copyright Justin Bishop, 2026

import XCTest

final class FeedbackTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testSendsFeedbackFromTheCurrentItems() throws {
    let app = XCUIApplication.pantryDates()
    app.navigationBars["Food"].buttons["More"].tap()
    app.buttons["Send Feedback"].tap()
    let bar = app.navigationBars["Send Feedback"]
    XCTAssertTrue(bar.waitForExistence(timeout: 10))
    XCTAssertFalse(bar.buttons["Send"].isEnabled)
    try app.performPantryDatesAudit()

    let message = app.textFields["Your Feedback"]
    message.tap()
    message.typeText("Dates are hard to change")
    bar.buttons["Send"].tap()
    XCTAssertTrue(app.staticTexts["Thanks for Your Feedback"].waitForExistence(timeout: 10))
    try app.performPantryDatesAudit()
    bar.buttons["Done"].tap()
    XCTAssertTrue(app.navigationBars["Food"].waitForExistence(timeout: 10))
  }

  // A build that doesn't report, such as Dev, has nowhere to send it.
  @MainActor
  func testSaysWhenTheBuildSendsNoFeedback() throws {
    let app = XCUIApplication.pantryDates(acceptsFeedback: false)
    app.navigationBars["Food"].buttons["More"].tap()
    app.buttons["Send Feedback"].tap()
    let bar = app.navigationBars["Send Feedback"]
    XCTAssertTrue(bar.waitForExistence(timeout: 10))
    let explanation = "This build sends no feedback. Send it from the TestFlight build."
    XCTAssertTrue(app.staticTexts[explanation].exists)
    try app.performPantryDatesAudit()

    app.textFields["Your Feedback"].tap()
    app.textFields["Your Feedback"].typeText("Dates are hard to change")
    XCTAssertFalse(bar.buttons["Send"].isEnabled)
  }
}
