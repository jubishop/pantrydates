// Copyright Justin Bishop, 2026

import XCTest

// Steps the UI tests share, on Pantry Dates Dev's own database in the Simulator. The app's buttons
// that show only a symbol go by the symbol's name.
extension XCUIApplication {
  // Launches Pantry Dates Dev, on an empty database unless `fresh` is false. It suggests a glass of
  // milk as every food's icon, and accepts feedback that goes nowhere unless `acceptsFeedback` is
  // false.
  @MainActor
  static func pantryDates(fresh: Bool = true, acceptsFeedback: Bool = true) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchEnvironment["PANTRYDATES_SAMPLE_ICONS"] = "1"
    if acceptsFeedback { app.launchEnvironment["PANTRYDATES_FAKE_FEEDBACK"] = "1" }
    app.launchEnvironment["PANTRYDATES_ANIMATIONS"] = "0"
    if fresh { app.launchEnvironment["PANTRYDATES_FRESH_DATA"] = "1" }
    app.launch()
    XCTAssertTrue(app.navigationBars["Food"].waitForExistence(timeout: 30))
    return app
  }

  // Adds an item that expires today from the current items' screen, and comes back to it.
  @MainActor
  func addItem(_ name: String, refrigerated: Bool = false, flagged: Bool = false) {
    navigationBars["Food"].buttons["plus"].tap()
    let bar = navigationBars["New Item"]
    XCTAssertTrue(bar.waitForExistence(timeout: 10))
    XCTAssertFalse(bar.buttons["Save"].isEnabled)
    let field = textFields["Item Name"]
    field.tap()
    field.typeText(name)
    if flagged { turnOn("Flagged") }
    if refrigerated { turnOn("Refrigerated") }
    bar.buttons["Save"].tap()
    XCTAssertTrue(row(name).waitForExistence(timeout: 10), name)
  }

  // A row's switch is as wide as the row, and only its end turns it on.
  @MainActor
  func turnOn(_ name: String) {
    let row = switches[name].firstMatch
    row.switches.firstMatch.tap()
    XCTAssertEqual(row.value as? String, "1", name)
  }

  // An item's row, on the current items' screen.
  @MainActor
  func row(_ name: String) -> XCUIElement {
    collectionViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
  }

  // Shows the current or finished items, from the tab bar, which an iPad has at its top.
  @MainActor
  func openTab(_ name: String) {
    buttons[name].firstMatch.tap()
  }
}
