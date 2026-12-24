// Copyright Justin Bishop, 2026

import XCTest

// The switch that turns the app's own reports off, in the Food screen's More menu.
final class ProblemReportsTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testTurnsOffAndOnAndStaysThatWay() throws {
    var app = XCUIApplication.pantryDates()
    var toggle = openMenu(in: app)
    XCTAssertTrue(toggle.isSelected, "Reports start on")
    try app.performPantryDatesAudit()
    toggle.tap()
    XCTAssertTrue(toggle.wait(for: \.isSelected, toEqual: false, timeout: 10))
    try app.performPantryDatesAudit()

    app = XCUIApplication.pantryDates(.kept)
    toggle = openMenu(in: app)
    XCTAssertFalse(toggle.isSelected, "A relaunch turned reports back on")
    toggle.tap()
    XCTAssertTrue(toggle.wait(for: \.isSelected, toEqual: true, timeout: 10))

    app = XCUIApplication.pantryDates(.kept)
    XCTAssertTrue(openMenu(in: app).isSelected, "A relaunch turned reports back off")
  }

  @MainActor
  private func openMenu(in app: XCUIApplication) -> XCUIElement {
    app.navigationBars["Food"].buttons["More"].tap()
    let toggle = app.buttons["Send Problem Reports"]
    XCTAssertTrue(toggle.waitForExistence(timeout: 10))
    return toggle
  }
}
