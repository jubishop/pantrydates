// Copyright Justin Bishop, 2026

import XCTest

// The switch that turns the app's own reports off, in the Food screen's More menu and where that
// screen can't show.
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

  // The app reports the failure at each launch and each try.
  @MainActor
  func testTurnsOffAndOnWhenFoodCannotBeUpdated() throws {
    let app = XCUIApplication.pantryDates(.brokenVersion1)
    let toggle = app.switches["Send Problem Reports"].firstMatch
    XCTAssertTrue(toggle.waitForExistence(timeout: 30))
    XCTAssertEqual(toggle.text, "1", "Reports start on")
    try app.performPantryDatesAudit()
    toggle.switches.firstMatch.tap()
    XCTAssertTrue(toggle.wait(for: \.text, toEqual: "0", timeout: 10))
    try app.performPantryDatesAudit()

    app.buttons["Try Again"].tap()
    XCTAssertTrue(toggle.waitForExistence(timeout: 10))
    XCTAssertEqual(toggle.text, "0", "Another try turned reports back on")
    toggle.switches.firstMatch.tap()
    XCTAssertTrue(toggle.wait(for: \.text, toEqual: "1", timeout: 10))
  }

  @MainActor
  private func openMenu(in app: XCUIApplication) -> XCUIElement {
    app.navigationBars["Food"].buttons["More"].tap()
    let toggle = app.buttons["Send Problem Reports"]
    XCTAssertTrue(toggle.waitForExistence(timeout: 10))
    return toggle
  }
}
