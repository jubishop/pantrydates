// Copyright Justin Bishop, 2026

import XCTest

// Switching between the current and finished food.
final class ListTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  // Both lists' bars start at the same height, at launch and after every switch. On an iPad that is
  // right under the status bar, and an iPhone's Dynamic Island takes more. An iPad's picker also has
  // a name for VoiceOver.
  @MainActor
  func testOpensBothListsAtTheTop() {
    let app = XCUIApplication.pantryDates(.version1)
    let top = app.navigationBars["Food"].frame.minY
    if UIDevice.current.userInterfaceIdiom == .pad {
      let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
      XCTAssertEqual(top, system.statusBars.firstMatch.frame.maxY)
      XCTAssertTrue(app.otherElements["List"].buttons["Finished"].exists, "The picker's name")
    }
    for list in ["Finished", "Food", "Finished"] {
      app.openList(list)
      XCTAssertEqual(app.navigationBars[list].frame.minY, top, list)
    }
  }

  // Each list keeps its own search while the other shows. An iPad's lists switch with the keyboard
  // up, and an iPhone's keyboard covers its tabs until a search ends.
  @MainActor
  func testKeepsEachListsSearch() {
    let app = XCUIApplication.pantryDates(.version1)
    let field = app.searchFields.firstMatch
    let end = UIDevice.current.userInterfaceIdiom == .pad ? "" : "\n"
    app.search("oat" + end)
    XCTAssertTrue(app.row("Rice").waitForNonExistence(timeout: 10))

    app.openList("Finished")
    XCTAssertTrue(app.row("Bread").waitForExistence(timeout: 10))
    app.search("bread" + end)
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
}
