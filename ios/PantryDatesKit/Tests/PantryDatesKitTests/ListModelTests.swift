// Copyright Justin Bishop, 2026

import ClipArt
import Foundation
import Testing

@testable import PantryDatesKit

@MainActor
struct CurrentItemsModelTests {
  private let kitchen: Kitchen
  private let model: CurrentItemsModel

  init() throws {
    kitchen = try Kitchen()
    model = CurrentItemsModel(services: kitchen.services)
  }

  // Each section's name with its items' names.
  private var shown: [String: [String]] {
    guard case .sections(let sections) = model.contents else { return [:] }
    return Dictionary(
      uniqueKeysWithValues: sections.map { ($0.place.name, $0.items.map(\.food.name)) }
    )
  }

  // Waits for the list to show what `condition` looks for. The database tells the model of a change
  // soon after it.
  private func until(_ condition: () -> Bool) async throws {
    while !condition() {
      try Task.checkCancellation()
      await Task.yield()
    }
  }

  @Test func groupsFoodByPlace() throws {
    try kitchen.add("Rice", december(20))
    try kitchen.add("Milk", place: .fridge, december(9))
    try kitchen.add("Beans", december(12))
    #expect(model.contents == .loading)

    model.start()

    #expect(shown == ["Pantry": ["Beans", "Rice"], "Fridge": ["Milk"]])
    model.search = "RI"
    #expect(shown == ["Pantry": ["Rice"]])
    model.search = "x"
    #expect(model.contents == .noMatches)
  }

  @Test(.timeLimit(.minutes(1)))
  func showsOnlyFlaggedFood() async throws {
    try kitchen.add("Rice", december(20))
    model.start()
    model.showsFlaggedOnly = true
    #expect(model.contents == .noFlaggedFood)
    guard case .noFlaggedFood = model.contents else { return }

    model.toggleFlag(try #require(try kitchen.current.first))
    try await until { shown == ["Pantry": ["Rice"]] }
    model.toggleFlag(try #require(try kitchen.current.first))
    try await until { model.contents == .noFlaggedFood }
  }

  @Test(.timeLimit(.minutes(1)))
  func finishingTheLastDateClosesTheItem() async throws {
    let id = try kitchen.add("Milk", december(9), december(20))
    model.start()
    model.selection = id
    let item = try #require(model.selectedItem)

    model.finish(item)
    try await until { model.selectedItem?.dates.count == 1 }
    #expect(model.selectedItem?.days == [december(20)])
    model.finish(item, item.dates[1])
    try await until { model.contents == .noFood }

    #expect(model.selection == nil)
    #expect(try kitchen.finished.count == 2)
  }

  @Test func removesADateOrAWholeItem() throws {
    try kitchen.add("Milk", december(9), december(20))
    let item = try #require(try kitchen.current.first)
    model.remove(item.soonest)
    #expect(try kitchen.item(item.id).days == [december(20)])
    model.delete(item)
    #expect(try kitchen.current.isEmpty && kitchen.finished.isEmpty)
  }

  @Test func saysWhenAChangeFails() throws {
    try kitchen.add("Milk", december(9))
    let item = try #require(try kitchen.current.first)
    try kitchen.breakDatabase()
    model.finish(item)
    #expect(model.problem?.contains("couldn't save") == true)
    #expect(kitchen.failures.reported == [.finishItem])
    #expect(try kitchen.current.count == 1)
  }
}

@MainActor
struct FinishedItemsModelTests {
  private let kitchen: Kitchen
  private let model: FinishedItemsModel

  init() throws {
    kitchen = try Kitchen()
    model = FinishedItemsModel(services: kitchen.services)
  }

  @Test func listsAndSearchesWhatWasFinished() throws {
    model.start()
    #expect(model.contents == .noFood)
    try kitchen.finish(try kitchen.add("Milk", december(9)), at: december(8).noon())
    try kitchen.finish(try kitchen.add("Eggs", december(9)), at: december(9).noon())
    let model = FinishedItemsModel(services: kitchen.services)
    model.start()

    guard case .items(let items) = model.contents else {
      Issue.record("It shows no items")
      return
    }
    #expect(items.map(\.food.name) == ["Eggs", "Milk"])
    model.search = "mil"
    guard case .items(let found) = model.contents else {
      Issue.record("It finds no items")
      return
    }
    #expect(found.map(\.food.name) == ["Milk"])
    model.search = "x"
    #expect(model.contents == .noMatches)
  }

  @Test func addsAFinishedItemAgain() throws {
    try kitchen.finish(
      try kitchen.add(
        "Milk",
        note: "Whole",
        flagged: true,
        place: .fridge,
        drawing: .chosen(key: "coffee"),
        december(1)
      )
    )
    model.addAgain(try #require(try kitchen.finished.first))
    let form = try #require(model.form)
    #expect(form.purpose == .add && form.suggestions.isEmpty && form.canSave)
    #expect(form.drawing.key == "coffee")
    #expect(form.draft.dates.map(\.day) == [.today])

    form.save()

    let milk = try #require(try kitchen.current.first)
    #expect(milk.food.name == "Milk" && milk.note == "Whole")
    #expect(milk.isFlagged && milk.place == .fridge)
    #expect(try kitchen.finished.count == 1)
  }

  @Test func deletesAFinishedItem() throws {
    try kitchen.finish(try kitchen.add("Milk", december(1)))
    model.delete(try #require(try kitchen.finished.first))
    #expect(try kitchen.finished.isEmpty)
    #expect(try kitchen.foodNames.isEmpty)
  }
}
