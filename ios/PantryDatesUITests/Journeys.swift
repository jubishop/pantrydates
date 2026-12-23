// Copyright Justin Bishop, 2026

import XCTest

// Steps the UI tests share, on Pantry Dates Dev's own database in the Simulator.
extension XCUIApplication {
  // What Pantry Dates Dev starts with: nothing, the food from the last launch, or the made-up food
  // that version 1.0 left, which it moves over, or can't when it is broken.
  enum StartingData: String {
    case fresh
    case kept
    case version1 = "version-1"
    case brokenVersion1 = "broken-version-1"
  }

  // Launches Pantry Dates Dev with a made-up model to match drawings. It accepts feedback that goes
  // nowhere unless `acceptsFeedback` is false. A test of something that animations can break sets
  // `animates`.
  @MainActor
  static func pantryDates(
    _ data: StartingData = .fresh,
    acceptsFeedback: Bool = true,
    animates: Bool = false
  ) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchEnvironment["PANTRYDATES_DATA"] = data.rawValue
    app.launchEnvironment["PANTRYDATES_SAMPLE_DRAWINGS"] = "1"
    if acceptsFeedback { app.launchEnvironment["PANTRYDATES_FAKE_FEEDBACK"] = "1" }
    if !animates { app.launchEnvironment["PANTRYDATES_ANIMATIONS"] = "0" }
    app.launch()
    if data != .brokenVersion1 {
      XCTAssertTrue(app.navigationBars["Food"].waitForExistence(timeout: 30))
    }
    return app
  }

  // MARK: The lists

  // A food's row in either list, whose value says when it expires or was finished.
  @MainActor
  func row(_ name: String) -> XCUIElement { rows(name).firstMatch }

  @MainActor
  func rows(_ name: String) -> XCUIElementQuery {
    let says = "(value BEGINSWITH 'Expire' OR value BEGINSWITH 'Finished')"
    return collectionViews.buttons.matching(NSPredicate(format: "label == %@ AND \(says)", name))
  }

  // Shows the current or finished food, from an iPhone's tab bar or an iPad's picker over the list.
  @MainActor
  func openList(_ name: String) {
    buttons[name].firstMatch.tap()
    XCTAssertTrue(navigationBars[name].waitForExistence(timeout: 10), name)
  }

  // Opens a food's details, which an iPad shows beside the list.
  @MainActor
  func openDetails(_ name: String) {
    row(name).tap()
    XCTAssertTrue(navigationBars[name].waitForExistence(timeout: 10), name)
  }

  // Goes back to a list from its details, on an iPhone, which shows one at a time.
  @MainActor
  func closeDetails(to list: String = "Food") {
    if !navigationBars[list].exists { navigationBars.buttons.element(boundBy: 0).tap() }
    XCTAssertTrue(navigationBars[list].waitForExistence(timeout: 10))
  }

  @MainActor
  func search(_ text: String) {
    let field = searchFields.firstMatch
    field.tap()
    field.typeText(text)
  }

  // MARK: The form

  @MainActor
  var nameField: XCUIElement { textFields["Name"] }

  @MainActor
  var noteField: XCUIElement {
    descendants(matching: .any).matching(NSPredicate(format: "label == 'Note'"))
      .matching(NSPredicate(format: "elementType IN {49, 52}")).firstMatch
  }

  // The drawing in the form, whose value names it and which opens the drawings.
  @MainActor
  var drawingButton: XCUIElement { buttons["Change Drawing"] }

  @MainActor
  func openNewFood() {
    navigationBars["Food"].buttons["Add Food"].tap()
    XCTAssertTrue(navigationBars["New Food"].waitForExistence(timeout: 10))
    XCTAssertFalse(navigationBars["New Food"].buttons["Save"].isEnabled)
  }

  // Saves a form and comes back to what it was over.
  @MainActor
  func save(_ form: String) {
    navigationBars[form].buttons["Save"].tap()
    XCTAssertTrue(navigationBars[form].waitForNonExistence(timeout: 10))
  }

  // Adds a food that expires today from the current list, and comes back to it.
  @MainActor
  func addFood(_ name: String, place: String = "Pantry", flagged: Bool = false) {
    openNewFood()
    nameField.tap()
    nameField.typeText(name + "\n")
    if place != "Pantry" { buttons[place].firstMatch.tap() }
    if flagged { turnOn("Flagged") }
    save("New Food")
    XCTAssertTrue(row(name).waitForExistence(timeout: 10), name)
  }

  // A row's switch is as wide as the row, and only its end turns it on.
  @MainActor
  func turnOn(_ name: String) {
    let row = switches[name].firstMatch
    row.switches.firstMatch.tap()
    XCTAssertEqual(row.value as? String, "1", name)
  }
}

extension XCUIElement {
  var text: String { (value as? String) ?? "" }
}
