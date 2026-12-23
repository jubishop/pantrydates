// Copyright Justin Bishop, 2026

import Foundation
import GRDB
import Testing

@testable import PantryDatesKit

struct ItemStorageTests {
  private let kitchen: Kitchen
  private var database: AppDatabase { kitchen.database }

  init() throws {
    kitchen = try Kitchen()
  }

  private func draft(of id: UUID) throws -> ItemDraft {
    let item = try kitchen.item(id)
    return ItemDraft(
      name: item.food.name,
      note: item.note,
      isFlagged: item.isFlagged,
      place: item.place,
      dates: item.dates.map { ItemDraft.DraftDate(entry: $0.id, day: $0.expiration.day) }
    )
  }

  @Test func listsItemsByTheirSoonestDate() throws {
    try kitchen.add("Rice", december(20))
    try kitchen.add("Milk", note: "Whole", flagged: true, place: .fridge, december(30), december(9))
    try kitchen.add("Eggs", place: .fridge, december(12))

    let items = try kitchen.current

    #expect(items.map(\.food.name) == ["Milk", "Eggs", "Rice"])
    let milk = try #require(items.first)
    #expect(milk.days == [december(9), december(30)])
    #expect(milk.note == "Whole" && milk.isFlagged && milk.place == .fridge)
    #expect(milk.expirationText(on: december(8)) == "Expires tomorrow, 1 more date")
  }

  // Two items of one food stay two, each with its own note and place.
  @Test func keepsItemsOfOneFoodApart() throws {
    try kitchen.add("Milk", note: "Whole", place: .fridge, december(9))
    try kitchen.add(" MILK ", note: "Powdered", december(12))

    let items = try kitchen.current
    #expect(items.map(\.note) == ["Whole", "Powdered"])
    #expect(items.map(\.place) == [.fridge, .pantry])
    #expect(items.map(\.food.name) == ["MILK", "MILK"])
    #expect(try kitchen.foodNames == ["MILK"])
  }

  @Test func finishesOneDateAtATimeAndKeepsWhatItWas() throws {
    let id = try kitchen.add(
      "Milk",
      note: "Whole",
      flagged: true,
      place: .fridge,
      december(20),
      december(9)
    )
    try database.finish(entry: try kitchen.item(id).soonest.id, at: december(8).noon())
    #expect(try kitchen.item(id).days == [december(20)])
    var draft = try draft(of: id)
    draft.note = "Skim"
    try database.update(id, to: draft, removing: [])
    try database.finish(entry: try kitchen.item(id).soonest.id, at: december(10).noon())

    #expect(try kitchen.current.isEmpty)
    let finished = try kitchen.finished
    #expect(finished.map(\.note) == ["Skim", "Whole"])
    #expect(finished.map(\.expiration?.day) == [december(20), december(9)])
    #expect(finished.allSatisfy { $0.isFlagged && $0.place == .fridge })
    #expect(finished.last?.finishedText(on: december(9)) == "Finished yesterday")
  }

  @Test func editsAnItemAndItsDates() throws {
    let id = try kitchen.add("Milk", december(9), december(20))
    var draft = try draft(of: id)
    draft.name = "Oat Milk"
    draft.place = .fridge
    let removed = try #require(draft.dates.removeLast().entry)
    draft.dates[0].day = december(11)
    draft.dates.append(ItemDraft.DraftDate(day: december(7)))

    try database.update(id, to: draft, removing: [removed])

    let item = try kitchen.item(id)
    #expect(try kitchen.current.count == 1)
    #expect(item.food.name == "Oat Milk" && item.place == .fridge)
    #expect(item.days == [december(7), december(11)])
    // Nothing else is Milk.
    #expect(try kitchen.foodNames == ["Oat Milk"])
  }

  @Test func renamingAnItemLeavesItsFoodsHistory() throws {
    try kitchen.finish(try kitchen.add("Milk", december(1)))
    let id = try kitchen.add("Milk", december(9))
    var draft = try draft(of: id)
    draft.name = "Oat Milk"

    try database.update(id, to: draft, removing: [])

    #expect(try kitchen.item(id).food.name == "Oat Milk")
    #expect(try kitchen.finished.map(\.food.name) == ["Milk"])
  }

  // Correcting a name forgets the wrong one, unless some of the item was finished under it.
  @Test func renamingAnItemMovesWhenItWasAdded() throws {
    try kitchen.add("Eggs", december(9))
    let id = try kitchen.add("Mlik", december(9), december(20))
    var draft = try draft(of: id)
    draft.name = "Milk"
    draft.place = .fridge
    try database.update(id, to: draft, removing: [])
    #expect(try database.knownFoods().map(\.food.name) == ["Milk", "Eggs"])
    #expect(try database.knownFoods().map(\.place) == [.fridge, .pantry])

    try database.finish(entry: try kitchen.item(id).soonest.id)
    draft = try self.draft(of: id)
    draft.name = "Oat Milk"
    try database.update(id, to: draft, removing: [])
    #expect(try database.knownFoods().map(\.food.name) == ["Oat Milk", "Milk", "Eggs"])
  }

  // Only the edit that corrects a name forgets the wrong one. Deleting what was finished under
  // another name leaves that food suggested, whatever changes in the item later.
  @Test func editingAnItemKeepsAFoodDeletedFromItsHistory() throws {
    let id = try kitchen.add("Milk", december(9), december(20))
    try database.finish(entry: try kitchen.item(id).soonest.id)
    var draft = try draft(of: id)
    draft.name = "Oat Milk"
    try database.update(id, to: draft, removing: [])
    try database.delete(entry: try #require(try kitchen.finished.first).id)
    #expect(try database.knownFoods().map(\.food.name) == ["Oat Milk", "Milk"])

    draft.note = "Open"
    try database.update(id, to: draft, removing: [])

    #expect(try database.knownFoods().map(\.food.name) == ["Oat Milk", "Milk"])
  }

  // A form can be open in one window while another changes its item.
  @Test func savingLeavesWhatWasFinishedMeanwhile() throws {
    let id = try kitchen.add("Milk", december(9), december(20))
    let draft = try draft(of: id)
    try database.finish(entry: try kitchen.item(id).soonest.id)

    try database.update(id, to: draft, removing: [])
    #expect(try kitchen.item(id).days == [december(20)])
    #expect(try kitchen.finished.count == 1)

    try kitchen.finish(id)
    #expect(throws: AppDatabase.Failure.itemGone) {
      try database.update(id, to: draft, removing: [])
    }
    #expect(try kitchen.finished.count == 2)
  }

  @Test func deletesWhatIsCurrentOrFinishedAlone() throws {
    let id = try kitchen.add("Milk", december(9), december(20))
    try database.finish(entry: try kitchen.item(id).soonest.id)
    let eggs = try kitchen.add("Eggs", december(12), december(13))

    try database.delete(entry: try kitchen.item(eggs).soonest.id)
    #expect(try kitchen.item(eggs).days == [december(13)])
    try database.delete(item: id)
    #expect(try kitchen.current.map(\.id) == [eggs])
    let finished = try kitchen.finished
    #expect(finished.map(\.food.name) == ["Milk"])

    // A food outlives its entries, to be suggested.
    try database.delete(entry: try #require(finished.first).id)
    #expect(try kitchen.finished.isEmpty)
    #expect(try kitchen.foodNames == ["Milk", "Eggs"])
  }

  @Test func flagsEveryDateOfAnItem() throws {
    let id = try kitchen.add("Milk", december(9), december(20))
    try database.setFlagged(true, item: id)
    #expect(try kitchen.item(id).isFlagged)
    try kitchen.finish(id)
    #expect(try kitchen.finished.allSatisfy(\.isFlagged))
  }

  // By how often each was added, then how lately, with the last place it was, whether it is current,
  // finished, or deleted.
  @Test func knowsEveryFoodTheMostAddedFirst() throws {
    try kitchen.finish(try kitchen.add("Milk", december(1)))
    try kitchen.finish(try kitchen.add("Bread", december(1), december(2), december(3)))
    try kitchen.add("milk", place: .fridge, december(9))
    try kitchen.add("Eggs", place: .fridge, december(9))
    for _ in 1...3 { try database.delete(item: try kitchen.add("Beans", december(9))) }

    let known = try database.knownFoods()

    #expect(known.map(\.food.name) == ["Beans", "milk", "Eggs", "Bread"])
    #expect(known.map(\.place) == [.pantry, .fridge, .fridge, .pantry])
    #expect(known.map(\.isListed) == [false, true, true, true])
  }

  // A second export takes the first one's place.
  @Test func exportsACopyOfTheDatabase() throws {
    try kitchen.add("Milk", december(9))
    _ = try database.export(to: kitchen.directory)
    try kitchen.add("Eggs", december(12))

    let copy = try database.export(to: kitchen.directory)

    #expect(copy.lastPathComponent == "pantrydates.sqlite")
    let names = try DatabaseQueue(path: copy.path(percentEncoded: false))
      .read { try String.fetchAll($0, sql: "SELECT name FROM food ORDER BY id") }
    #expect(names == ["Milk", "Eggs"])
  }
}
