// Copyright Justin Bishop, 2026

import Foundation
import GRDB
import Testing

@testable import PantryDatesKit

// Each test has a database of its own, in a folder that goes when the test ends.
final class AppDatabaseTests {
  private let directory = URL.temporaryDirectory
    .appending(path: "PantryDatesKitTests-\(UUID().uuidString)")
  private let database: AppDatabase

  init() throws {
    database = try AppDatabase(directory: directory)
  }

  deinit {
    do {
      try FileManager.default.removeItem(at: directory)
    } catch {
      Issue.record(error, "Could not remove \(directory)")
    }
  }

  private func add(_ name: String, _ dates: Date...) throws -> Int64 {
    var item = FoodItem(name: name, notes: "\(name) notes", flagged: true, refrigerated: true)
    return try database.saveNewItem(&item, expirationDates: dates)
  }

  private func item(_ id: Int64) async throws -> FoodItemInfo {
    try #require(try await database.currentItems().first { $0.id == id })
  }

  @Test func showsItemsByTheirSoonestDateAndUndatedOnesLast() async throws {
    _ = try add("Rice")
    _ = try add("Milk", december(20), december(9))
    _ = try add("Eggs", december(12))

    let items = try await database.currentItems()

    #expect(items.map(\.foodItem.name) == ["Milk", "Eggs", "Rice"])
    #expect(items.first?.mostImminentDate == december(9))
    #expect(items.first?.sortedDates.map(\.date) == [december(9), december(20)])
    #expect(items.first?.foodItem.notes == "Milk notes")
    #expect(items.last?.mostImminentDate == nil)
  }

  @Test func savesChangesToAnItem() async throws {
    let id = try add("Milk", december(9))
    var milk = try await item(id).foodItem
    milk.name = "Oat Milk"
    milk.refrigerated = false

    #expect(try database.saveItem(&milk) == id)
    try database.toggleFlagged(id: id)
    try database.updateSymbol(id: id, symbolName: "milk")

    let saved = try await item(id).foodItem
    #expect(saved.name == "Oat Milk")
    #expect(!saved.refrigerated)
    #expect(!saved.flagged)
    #expect(saved.symbolName == "milk")
  }

  @Test func changesAnItemsDates() async throws {
    let id = try add("Milk", december(9))
    var added = try database.addExpirationDate(foodItemId: id, date: december(20))
    #expect(try await item(id).sortedDates.map(\.date) == [december(9), december(20)])

    added.date = december(7)
    try database.updateExpirationDate(added)
    #expect(try await item(id).sortedDates.map(\.date) == [december(7), december(9)])

    try database.deleteExpirationDate(added)
    #expect(try await item(id).sortedDates.map(\.date) == [december(9)])
  }

  // Finishing one of an item's dates keeps the item for the others.
  @Test func finishesTheSoonestDateThenTheItem() async throws {
    let id = try add("Milk", december(20), december(9))

    try database.finishItemDate(try await item(id))
    #expect(try await item(id).sortedDates.map(\.date) == [december(20)])
    try database.finishItemDate(try await item(id))

    #expect(try await database.currentItems().isEmpty)
    let finished = try await database.finishedItems()
    #expect(finished.map(\.name) == ["Milk", "Milk"])
    #expect(finished.allSatisfy { $0.notes == "Milk notes" && $0.flagged && $0.refrigerated })
  }

  @Test func finishesTheDateGiven() async throws {
    let id = try add("Milk", december(9), december(20))
    let info = try await item(id)

    try database.finishItemDate(info, expirationDate: info.sortedDates.last)

    #expect(try await item(id).sortedDates.map(\.date) == [december(9)])
  }

  @Test func deletesAnItemWithItsDatesAndFinishesNothing() async throws {
    let milk = try add("Milk", december(9))
    _ = try add("Eggs", december(12))
    try database.deleteItem(id: milk)
    try database.deleteItem(try #require(try await database.currentItems().first).foodItem)

    #expect(try await database.currentItems().isEmpty)
    #expect(try await database.finishedItems().isEmpty)
    #expect(try await database.writer.read { try ExpirationDate.fetchCount($0) } == 0)
  }

  @Test func suggestsEachFinishedNameOnceLastFinishedFirst() async throws {
    try await database.writer.write { db in
      for (day, name) in [(1, "Milk"), (2, "Eggs"), (3, "Milk"), (4, "Rice")] {
        var item = FinishedItem(name: name, finishedDate: december(day))
        try item.insert(db)
      }
    }
    #expect(try database.fetchDistinctFinishedNames() == ["Rice", "Milk", "Eggs"])
    let finished = try await database.finishedItems()
    #expect(finished.map(\.name) == ["Rice", "Milk", "Eggs", "Milk"])

    try database.deleteFinishedItem(try #require(finished.first))
    #expect(try database.fetchDistinctFinishedNames() == ["Milk", "Eggs"])
  }

  // A second export takes the first one's place.
  @Test func exportsACopyOfTheDatabase() async throws {
    _ = try add("Milk", december(9))
    _ = try database.export(to: directory)
    _ = try add("Eggs", december(12))

    let copy = try database.export(to: directory)

    #expect(copy.lastPathComponent == "pantrydates.sqlite")
    let names = try await DatabaseQueue(path: copy.path(percentEncoded: false))
      .read { try String.fetchAll($0, sql: "SELECT name FROM foodItem ORDER BY id") }
    #expect(names == ["Milk", "Eggs"])
  }
}

struct MigrationTests {
  // The migrations that version 1.0, build 23, shipped with. Phones that have it ran exactly these,
  // so a later version may only add to them.
  @Test func keepsTheMigrationsThatShipped() {
    let shipped = (1...13).map { "v\($0)" }
    #expect(Array(AppDatabase.migrator.migrations.prefix(shipped.count)) == shipped)
  }

  // Version 1.0 keeps its database at this name, and an update has to find it.
  @Test func opensTheDatabaseThatShipped() async throws {
    let directory = URL.temporaryDirectory.appending(path: "PantryDates-\(UUID().uuidString)")
    defer {
      do {
        try FileManager.default.removeItem(at: directory)
      } catch {
        Issue.record(error, "Could not remove \(directory)")
      }
    }
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let shipped = try DatabaseQueue(
      path: directory.appending(path: "db.sqlite").path(percentEncoded: false)
    )
    try AppDatabase.migrator.migrate(shipped, upTo: "v12")
    try await shipped.write { db in
      try db.execute(
        sql: """
          INSERT INTO foodItem (name, expirationDate, flagged, notes, refrigerated, symbolName)
          VALUES ('Milk', ?, 1, 'Whole', 1, 'milk')
          """,
        arguments: [december(9)]
      )
    }
    try AppDatabase.migrator.migrate(shipped, upTo: "v13")
    try shipped.close()

    let items = try await AppDatabase(directory: directory).currentItems()

    let milk = try #require(items.first)
    #expect(items.count == 1)
    #expect(milk.foodItem.name == "Milk")
    #expect(milk.foodItem.notes == "Whole")
    #expect(milk.foodItem.flagged && milk.foodItem.refrigerated)
    #expect(milk.sortedDates.map(\.date) == [december(9)])
  }
}
