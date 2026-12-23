// Copyright Justin Bishop, 2026

import XCTest

final class FormTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  // Oat Milk is in the fridge now, and Oatmeal was finished. Their rows show above the keyboard,
  // right under the name, and choosing one leaves the rest of the form alone.
  @MainActor
  func testTypingPartOfANameSuggestsCurrentAndFinishedFood() throws {
    let app = XCUIApplication.pantryDates(.version1)
    app.openNewFood()
    app.turnOn("Flagged")
    app.nameField.tap()
    XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
    app.nameField.typeText("oat")

    let oatMilk = app.buttons["Use Oat Milk"]
    let oatmeal = app.buttons["Use Oatmeal"]
    XCTAssertTrue(oatMilk.waitForExistence(timeout: 10))
    for suggestion in [oatMilk, oatmeal] {
      XCTAssertTrue(suggestion.isHittable)
      XCTAssertGreaterThanOrEqual(suggestion.frame.minY, app.nameField.frame.maxY)
      XCTAssertLessThanOrEqual(suggestion.frame.maxY, app.keyboards.firstMatch.frame.minY)
    }
    XCTAssertFalse(app.buttons["Use Bread"].exists)
    try app.performPantryDatesAudit()

    oatMilk.tap()
    XCTAssertTrue(oatMilk.waitForNonExistence(timeout: 10))
    XCTAssertEqual(app.nameField.text, "Oat Milk")
    XCTAssertEqual(app.drawingButton.text, "Oat milk")
    XCTAssertTrue(app.buttons["Fridge"].firstMatch.isSelected)
    XCTAssertEqual(app.switches["Flagged"].firstMatch.text, "1")
    XCTAssertFalse(app.noteField.text.contains("Unsweetened"))
    app.save("New Food")
    XCTAssertTrue(app.rows("Oat Milk").element(boundBy: 1).waitForExistence(timeout: 10))
  }

  // The app draws what a name says, until a person chooses a drawing, which stays with the food.
  @MainActor
  func testChoosesADrawingThatStaysThroughARename() throws {
    let app = XCUIApplication.pantryDates()
    app.openNewFood()
    XCTAssertEqual(app.drawingButton.text, "Grocery bag")
    app.nameField.typeText("Sample Cola\n")
    XCTAssertTrue(app.drawingButton.wait(for: \.text, toEqual: "Soda", timeout: 10))

    app.drawingButton.tap()
    XCTAssertTrue(app.navigationBars["Drawings"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Closest"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.buttons["Soda"].firstMatch.isSelected)
    app.search("oat milk\n")
    let oatMilk = app.buttons["Oat milk"]
    XCTAssertTrue(oatMilk.waitForExistence(timeout: 10))
    XCTAssertFalse(app.staticTexts["Closest"].exists)
    // With one drawing, so larger type pushes none off the screen.
    try app.performPantryDatesAudit()
    oatMilk.tap()
    XCTAssertTrue(app.drawingButton.waitForExistence(timeout: 10))
    XCTAssertEqual(app.drawingButton.text, "Oat milk")
    app.save("New Food")

    app.openDetails("Sample Cola")
    app.navigationBars.buttons["Edit"].tap()
    XCTAssertTrue(app.navigationBars["Edit Food"].waitForExistence(timeout: 10))
    app.nameField.tap()
    app.nameField.typeText(" Zero\n")
    XCTAssertEqual(app.drawingButton.text, "Oat milk")
    app.save("Edit Food")
    XCTAssertTrue(app.navigationBars["Sample Cola Zero"].waitForExistence(timeout: 10))
  }

  @MainActor
  func testAddsAndRemovesDates() throws {
    let app = XCUIApplication.pantryDates()
    app.openNewFood()
    app.nameField.typeText("Eggs\n")
    app.buttons["Add Date"].tap()
    app.buttons["Add Date"].tap()
    let dates = app.datePickers
    XCTAssertEqual(dates.count, 3)
    try app.performPantryDatesAudit()
    dates.element(boundBy: 2).swipeLeft()
    app.buttons["Remove"].firstMatch.tap()
    XCTAssertTrue(dates.element(boundBy: 2).waitForNonExistence(timeout: 10))
    app.save("New Food")
    XCTAssertEqual(app.row("Eggs").text, "Expires today, 1 more date")
  }
}
