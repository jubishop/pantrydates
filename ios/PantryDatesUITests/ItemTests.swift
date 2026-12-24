// Copyright Justin Bishop, 2026

import XCTest

final class ItemTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testKeepsFoodItAddsAndEdits() throws {
    let app = XCUIApplication.pantryDates()
    XCTAssertTrue(app.staticTexts["No Food Yet"].exists)
    try app.performPantryDatesAudit()
    app.addFood("Rice")
    app.addFood("Milk", place: "Fridge")
    let fridge = app.staticTexts["Fridge"].firstMatch
    XCTAssertLessThan(app.row("Rice").frame.maxY, fridge.frame.minY)
    XCTAssertGreaterThanOrEqual(app.row("Milk").frame.minY, fridge.frame.maxY)
    XCTAssertEqual(app.row("Rice").text, "Expires today")
    try app.performPantryDatesAudit()

    app.openDetails("Rice")
    try app.performPantryDatesAudit()
    app.navigationBars.buttons["Edit"].tap()
    XCTAssertTrue(app.navigationBars["Edit Food"].waitForExistence(timeout: 10))
    try app.performPantryDatesAudit()
    app.noteField.tap()
    app.noteField.typeText("Brown")
    app.save("Edit Food")
    XCTAssertTrue(app.staticTexts["Brown"].waitForExistence(timeout: 10))
    app.closeDetails()
    XCTAssertEqual(app.row("Rice").text, "Expires today. Brown")

    app.terminate()
    let again = XCUIApplication.pantryDates(.kept)
    XCTAssertTrue(again.row("Milk").waitForExistence(timeout: 10))
    XCTAssertEqual(again.row("Rice").text, "Expires today. Brown")
  }

  @MainActor
  func testShowsOnlyFlaggedOrMatchingFood() throws {
    let app = XCUIApplication.pantryDates()
    app.addFood("Rice")
    let filter = app.navigationBars["Food"].buttons["Flagged Only"]
    filter.tap()
    XCTAssertTrue(app.staticTexts["No Flagged Food"].waitForExistence(timeout: 10))
    try app.performPantryDatesAudit()
    filter.tap()
    app.addFood("Beans", flagged: true)

    filter.tap()
    XCTAssertTrue(app.row("Rice").waitForNonExistence(timeout: 10))
    XCTAssertTrue(app.row("Beans").exists)
    app.row("Beans").swipeRight()
    app.buttons["Unflag"].firstMatch.tap()
    XCTAssertTrue(app.staticTexts["No Flagged Food"].waitForExistence(timeout: 10))
    filter.tap()
    XCTAssertTrue(app.row("Rice").waitForExistence(timeout: 10))

    app.search("ric")
    XCTAssertTrue(app.row("Beans").waitForNonExistence(timeout: 10))
    XCTAssertTrue(app.row("Rice").exists)
    app.searchFields.firstMatch.typeText("x")
    XCTAssertTrue(app.staticTexts["No Results"].waitForExistence(timeout: 10))
  }

  // Oat Milk has two dates. One is finished from its details and the other from the list, and each
  // keeps the date it expired.
  @MainActor
  func testFinishesEachDateOnItsOwn() throws {
    let app = XCUIApplication.pantryDates(.version1)
    XCTAssertTrue(app.row("Oat Milk").text.hasPrefix("Expires tomorrow, 1 more date. Flagged"))
    app.openDetails("Oat Milk")
    try app.performPantryDatesAudit()
    let finish = app.buttons.matching(
      NSPredicate(format: "label == 'Finish' AND value == 'Expires tomorrow'")
    )
    finish.firstMatch.tap()
    XCTAssertTrue(finish.firstMatch.waitForNonExistence(timeout: 10))
    app.closeDetails()
    XCTAssertFalse(app.row("Oat Milk").text.contains("more date"))

    app.row("Oat Milk").swipeLeft()
    app.buttons["Finish"].firstMatch.tap()
    XCTAssertTrue(app.row("Oat Milk").waitForNonExistence(timeout: 10))

    app.openList("Finished")
    XCTAssertTrue(app.row("Oat Milk").waitForExistence(timeout: 10))
    XCTAssertEqual(app.rows("Oat Milk").count, 2)
    XCTAssertEqual(app.row("Oat Milk").text, "Finished today. Flagged. Unsweetened")
    try app.performPantryDatesAudit()
    app.openDetails("Oat Milk")
    let texts = app.staticTexts.allElementsBoundByIndex.map(\.label)
    let expiration = try XCTUnwrap(texts.firstIndex(of: "Expiration Date"))
    // The row's label and its date, which follows it.
    let row = texts[expiration...].prefix(2)
    try app.performPantryDatesAudit(
      pushedOff: Set(row).union(["Add Again", "Delete from Finished"])
    )
  }

  // Deleting from an item's details asks first. The food is still suggested, until it is forgotten.
  @MainActor
  func testDeletesFoodAfterAsking() {
    let app = XCUIApplication.pantryDates(.version1)
    app.openDetails("Rice")
    app.buttons["Delete Food"].tap()
    let delete = app.buttons["Delete"].firstMatch
    XCTAssertTrue(delete.waitForExistence(timeout: 10))
    delete.tap()
    XCTAssertTrue(app.row("Rice").waitForNonExistence(timeout: 10))
    app.closeDetails()
    app.openList("Finished")
    XCTAssertFalse(app.row("Rice").exists)

    app.openList("Food")
    app.openNewFood()
    app.nameField.tap()
    app.nameField.typeText("ric")
    let rice = app.buttons["Use Rice"]
    XCTAssertTrue(rice.waitForExistence(timeout: 10))
    rice.swipeLeft()
    app.buttons["Forget"].firstMatch.tap()
    XCTAssertTrue(rice.waitForNonExistence(timeout: 10))
    XCTAssertEqual(app.nameField.text.lowercased(), "ric")
  }

  // Swiping away more than one date asks first. Animations are on, since a row that the list animates
  // away takes its question with it.
  @MainActor
  func testAsksBeforeSwipingAwaySeveralDates() {
    let app = XCUIApplication.pantryDates(.version1, animates: true)
    app.row("Oat Milk").swipeLeft()
    app.buttons["Delete"].firstMatch.tap()
    XCTAssertTrue(app.staticTexts["Delete Oat Milk?"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.row("Oat Milk").exists)
    app.buttons.matching(identifier: "Delete").allElementsBoundByIndex.last?.tap()
    XCTAssertTrue(app.row("Oat Milk").waitForNonExistence(timeout: 10))
    app.openList("Finished")
    XCTAssertTrue(app.row("Bread").waitForExistence(timeout: 10))
    XCTAssertFalse(app.row("Oat Milk").exists)
  }

  // Bread was finished twice, once as rye.
  @MainActor
  func testSearchesFinishedFoodAndAddsItAgainOrDeletesIt() throws {
    let app = XCUIApplication.pantryDates(.version1)
    app.openList("Finished")
    XCTAssertEqual(app.rows("Bread").count, 2)
    app.search("oat")
    XCTAssertTrue(app.row("Bread").waitForNonExistence(timeout: 10))
    app.row("Oatmeal").swipeRight()
    app.buttons["Add Again"].firstMatch.tap()
    let form = app.navigationBars["New Food"]
    XCTAssertTrue(form.waitForExistence(timeout: 10))
    XCTAssertEqual(app.nameField.text, "Oatmeal")
    XCTAssertEqual(app.noteField.text, "Steel cut")
    app.save("New Food")

    app.row("Oatmeal").swipeLeft()
    app.buttons["Delete"].firstMatch.tap()
    XCTAssertTrue(app.staticTexts["No Results"].waitForExistence(timeout: 10))
    try app.performPantryDatesAudit()
    app.openList("Food")
    XCTAssertEqual(app.row("Oatmeal").text, "Expires today. Steel cut")
  }

  @MainActor
  func testSharesTheDatabase() {
    let app = XCUIApplication.pantryDates()
    app.navigationBars["Food"].buttons["More"].tap()
    app.buttons["Export Database"].tap()
    let share = app.descendants(matching: .any)
      .matching(NSPredicate(format: "label CONTAINS 'Save to Files'")).firstMatch
    XCTAssertTrue(share.waitForExistence(timeout: 30))
  }
}
