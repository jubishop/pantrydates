// Copyright Justin Bishop, 2026

import XCTest

final class ItemTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testKeepsAnItemItAddsAndEdits() {
    let app = XCUIApplication.pantryDates()
    app.addItem("Rice")
    app.addItem("Milk", refrigerated: true)
    let fridge = app.staticTexts["Fridge"]
    XCTAssertLessThan(app.row("Rice").frame.maxY, fridge.frame.minY)
    XCTAssertGreaterThanOrEqual(app.row("Milk").frame.minY, fridge.frame.maxY)

    app.row("Rice").tap()
    let bar = app.navigationBars["Edit Item"]
    XCTAssertTrue(bar.waitForExistence(timeout: 10))
    app.textFields["Notes"].tap()
    app.textFields["Notes"].typeText("Brown")
    bar.buttons.element(boundBy: 0).tap()
    XCTAssertTrue(app.staticTexts["Brown"].waitForExistence(timeout: 10))

    app.terminate()
    let again = XCUIApplication.pantryDates(fresh: false)
    XCTAssertTrue(again.row("Milk").waitForExistence(timeout: 10))
    XCTAssertTrue(again.staticTexts["Brown"].exists)
  }

  @MainActor
  func testShowsOnlyFlaggedOrMatchingItems() {
    let app = XCUIApplication.pantryDates()
    app.addItem("Rice")
    app.addItem("Beans", flagged: true)

    let flag = app.navigationBars["Food"].buttons["flag"]
    flag.tap()
    XCTAssertTrue(app.row("Rice").waitForNonExistence(timeout: 10))
    XCTAssertTrue(app.row("Beans").exists)
    app.navigationBars["Food"].buttons["flag.fill"].tap()
    XCTAssertTrue(app.row("Rice").waitForExistence(timeout: 10))

    app.textFields["Filter"].tap()
    app.textFields["Filter"].typeText("ric")
    XCTAssertTrue(app.row("Beans").waitForNonExistence(timeout: 10))
    XCTAssertTrue(app.row("Rice").exists)
  }

  @MainActor
  func testFinishesAnItem() {
    let app = XCUIApplication.pantryDates()
    app.addItem("Oat Milk", refrigerated: true)
    app.row("Oat Milk").swipeLeft()
    // The Finished tab's button has the same symbol.
    app.collectionViews.buttons["checkmark.circle"].firstMatch.tap()
    XCTAssertTrue(app.row("Oat Milk").waitForNonExistence(timeout: 10))

    app.openTab("Finished")
    XCTAssertTrue(app.staticTexts["Oat Milk"].waitForExistence(timeout: 10))
  }

  @MainActor
  func testDeletesAnItemAfterAsking() {
    let app = XCUIApplication.pantryDates()
    app.addItem("Rice")
    app.row("Rice").tap()
    XCTAssertTrue(app.navigationBars["Edit Item"].waitForExistence(timeout: 10))
    app.navigationBars["Edit Item"].buttons["trash"].tap()
    let delete = app.buttons["Delete"].firstMatch
    XCTAssertTrue(delete.waitForExistence(timeout: 10))
    delete.tap()
    XCTAssertTrue(app.navigationBars["Food"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.row("Rice").waitForNonExistence(timeout: 10))
  }

  @MainActor
  func testSharesTheDatabase() {
    let app = XCUIApplication.pantryDates()
    app.navigationBars["Food"].buttons["square.and.arrow.up"].tap()
    let file = app.descendants(matching: .any)
      .matching(NSPredicate(format: "label CONTAINS 'pantrydates'")).firstMatch
    XCTAssertTrue(file.waitForExistence(timeout: 30))
  }
}
