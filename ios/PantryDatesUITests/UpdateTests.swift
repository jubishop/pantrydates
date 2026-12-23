// Copyright Justin Bishop, 2026

import XCTest

// Opening the food that version 1.0 left.
final class UpdateTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testMovesFoodFromVersion1() throws {
    let app = XCUIApplication.pantryDates(.version1)
    XCTAssertEqual(app.row("Crackers").text, "Expired 3 days ago")
    XCTAssertEqual(app.row("Yogurt").text, "Expires in 4 days")
    XCTAssertTrue(app.row("Rice").text.hasSuffix(". Brown"))
    XCTAssertEqual(
      app.row("Oat Milk").text,
      "Expires tomorrow, 1 more date. Flagged. Unsweetened"
    )
    try app.performPantryDatesAudit()
    let top = app.navigationBars["Food"].frame.minY
    app.openTab("Finished")
    XCTAssertEqual(app.navigationBars["Finished"].frame.minY, top)
    XCTAssertEqual(app.row("Bread").text, "Finished yesterday")
    XCTAssertEqual(app.row("Oatmeal").text, "Finished 2 days ago. Steel cut")
    try app.performPantryDatesAudit()
  }

  @MainActor
  func testSaysWhenFoodCannotBeMoved() throws {
    let app = XCUIApplication.pantryDates(.brokenVersion1)
    let title = app.staticTexts["Your Food Couldn't Be Updated"]
    XCTAssertTrue(title.waitForExistence(timeout: 30))
    try app.performPantryDatesAudit()
    app.buttons["Try Again"].tap()
    XCTAssertTrue(title.waitForExistence(timeout: 10))
    app.buttons["Send Feedback"].tap()
    XCTAssertTrue(app.navigationBars["Send Feedback"].waitForExistence(timeout: 10))
  }
}
