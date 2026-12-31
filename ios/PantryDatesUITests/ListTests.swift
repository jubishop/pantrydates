// Copyright Justin Bishop, 2026

import XCTest

// Switching between the current and finished food.
final class ListTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  // Both lists' bars start at the same height, at launch and after every switch.
  @MainActor
  func testOpensBothListsAtTheTop() {
    let app = XCUIApplication.pantryDates(.version1)
    let top = app.navigationBars["Food"].frame.minY
    for list in ["Finished", "Food", "Finished"] {
      app.openList(list)
      XCTAssertEqual(app.navigationBars[list].frame.minY, top, list)
    }
  }

  // Each list keeps its own search while the other shows. The keyboard covers the tabs until a
  // search ends.
  @MainActor
  func testKeepsEachListsSearch() {
    let app = XCUIApplication.pantryDates(.version1)
    let field = app.searchFields.firstMatch
    app.search("oat\n")
    XCTAssertTrue(app.row("Rice").waitForNonExistence(timeout: 10))

    app.openList("Finished")
    XCTAssertTrue(app.row("Bread").waitForExistence(timeout: 10))
    app.search("bread\n")
    XCTAssertTrue(app.row("Oatmeal").waitForNonExistence(timeout: 10))

    app.openList("Food")
    XCTAssertTrue(app.row("Oat Milk").waitForExistence(timeout: 10))
    XCTAssertFalse(app.row("Rice").exists)
    XCTAssertTrue(field.wait(for: \.text, toEqual: "oat", timeout: 10))
    app.openList("Finished")
    XCTAssertTrue(app.row("Bread").waitForExistence(timeout: 10))
    XCTAssertFalse(app.row("Oatmeal").exists)
    XCTAssertTrue(field.wait(for: \.text, toEqual: "bread", timeout: 10))
  }

  // UIKit hides the keyboard while a row's menu is open, and must not bring it back as the menu
  // closes. A finger that lifts after half a second still opens the menu, as one held longer does.
  @MainActor
  func testKeepsTheKeyboardClosedAfterARowsMenu() {
    let app = XCUIApplication.pantryDates(.version1)
    for (list, food, item) in [("Food", "Oat Milk", "Edit"), ("Finished", "Oatmeal", "Add Again")] {
      app.openList(list)
      app.search("oat")
      for seconds in [0.5, 1] {
        app.searchFields.firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
        app.row(food).press(forDuration: seconds)
        XCTAssertTrue(app.buttons[item].waitForExistence(timeout: 10))
        app.navigationBars[list].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons[item].waitForNonExistence(timeout: 10))
        XCTAssertFalse(app.keyboards.firstMatch.exists, "\(list), \(seconds) seconds")
        XCTAssertEqual(app.searchFields.firstMatch.text, "oat")
      }
    }
  }

  // UIKit brings the keyboard back over a list that its search field had focus in when a row's
  // details opened.
  @MainActor
  func testKeepsTheKeyboardClosedAfterARowsDetails() {
    let app = XCUIApplication.pantryDates(.version1, animates: true)
    for (list, food) in [("Food", "Oat Milk"), ("Finished", "Oatmeal")] {
      app.openList(list)
      app.search("oat")
      XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
      app.openDetails(food)
      app.closeDetails(to: list)
      XCTAssertTrue(app.row(food).waitForExistence(timeout: 10))
      XCTAssertFalse(app.keyboards.firstMatch.exists, list)
      XCTAssertEqual(app.searchFields.firstMatch.text, "oat")
    }
  }
}
