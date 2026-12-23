// Copyright Justin Bishop, 2026

import Foundation
import GRDB
import Testing

@testable import PantryDatesKit

// Accounts for every value in a database that version 1.0 left, once it has moved: a large made-up
// one, and a real phone's when PANTRYDATES_EXPORT names its file, which never goes in the
// repository. A failure says how many values differ, and never what they are.
struct MigrationAccountingTests {
  enum OldDatabase: Sendable {
    case madeUp
    case export(URL)

    static var all: [OldDatabase] {
      guard let path = ProcessInfo.processInfo.environment["PANTRYDATES_EXPORT"] else {
        return [.madeUp]
      }
      return [.madeUp, .export(URL(filePath: path))]
    }
  }

  private static let zone = TimeZone(identifier: "America/Los_Angeles") ?? .gmt

  // What an entry holds, with its food's name in the case that matches it, since foods whose names
  // differ only in case become one.
  private struct Entry: Hashable {
    let name: String
    let note: String
    let flagged: Bool
    let place: String
    // The day it expires, or the time it was finished.
    let date: String
  }

  @Test(arguments: OldDatabase.all)
  func movesEveryValue(from old: OldDatabase) throws {
    try withTemporaryDirectory { directory in
      let file = directory.appending(path: "db.sqlite")
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      switch old {
      case .madeUp: try writeMadeUpFood(to: file)
      case .export(let export): try FileManager.default.copyItem(at: export, to: file)
      }
      let queue = try DatabaseQueue(path: file.path(percentEncoded: false))
      let (oldCurrent, oldFinished) = try queue.read { db in
        (try Self.oldCurrent(db), try Self.oldFinished(db))
      }
      try queue.close()

      let database = try AppDatabase(directory: directory, timeZone: Self.zone)

      let (current, finished, foods) = try database.writer.read { db in
        (
          try Self.entries(db, dated: "expires", where: "finishedAt IS NULL"),
          try Self.entries(db, dated: "finishedAt", where: "finishedAt IS NOT NULL"),
          try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM food") ?? 0
        )
      }
      // Counts alone reach the expectations, which print what they compare.
      let names = Set((oldCurrent + oldFinished).map(\.name)).count
      let counts = [current.count, finished.count, foods]
      let expectedCounts = [oldCurrent.count, oldFinished.count, names]
      let differing = [
        Self.differing(current, oldCurrent), Self.differing(finished, oldFinished),
      ]
      #expect(counts == expectedCounts)
      #expect(differing == [0, 0])
      print("Moved \(counts[0]) current dates and \(counts[1]) finished, of \(counts[2]) foods")
    }
  }

  private static func oldCurrent(_ db: Database) throws -> [Entry] {
    var calendar = Calendar(identifier: .iso8601)
    calendar.timeZone = zone
    let day = Date.ISO8601FormatStyle(timeZone: zone).year().month().day()
    return
      try Row.fetchAll(
        db,
        sql: """
          SELECT foodItem.*, expirationDate.date FROM foodItem
          JOIN expirationDate ON expirationDate.foodItemId = foodItem.id
          """
      )
      .map { row in
        let date: Date = row["date"]
        return oldEntry(row, date: date.formatted(day))
      }
  }

  private static func oldFinished(_ db: Database) throws -> [Entry] {
    try Row.fetchAll(db, sql: "SELECT * FROM finishedItem")
      .map { row in oldEntry(row, date: row["finishedDate"]) }
  }

  private static func oldEntry(_ row: Row, date: String) -> Entry {
    let name: String = row["name"]
    let refrigerated: Bool = row["refrigerated"]
    return Entry(
      name: name.trimmingCharacters(in: .whitespaces).lowercased(),
      note: row["notes"],
      flagged: row["flagged"],
      place: refrigerated ? "fridge" : "pantry",
      date: date
    )
  }

  private static func entries(
    _ db: Database,
    dated column: String,
    where condition: String
  ) throws -> [Entry] {
    try Row.fetchAll(
      db,
      sql: """
        SELECT food.name, entry.* FROM entry JOIN food ON food.id = entry.foodId WHERE \(condition)
        """
    )
    .map { row in
      let name: String = row["name"]
      return Entry(
        name: name.lowercased(),
        note: row["note"],
        flagged: row["flagged"],
        place: row["place"],
        date: row[column]
      )
    }
  }

  // How many entries only one side has, counting each as often as it appears.
  private static func differing(_ lhs: [Entry], _ rhs: [Entry]) -> Int {
    var counts: [Entry: Int] = [:]
    for entry in lhs { counts[entry, default: 0] += 1 }
    for entry in rhs { counts[entry, default: 0] -= 1 }
    return counts.values.reduce(0) { $0 + abs($1) }
  }

  // A time from 2026 to 2030, to the millisecond.
  private static func time(_ random: inout SeededGenerator) -> Date {
    let seconds = Double(Int.random(in: 1_767_225_600...1_900_000_000, using: &random))
    return Date(
      timeIntervalSince1970: seconds + Double(Int.random(in: 0..<1000, using: &random)) / 1000
    )
  }

  // 60 items with up to three dates and 400 finished ones, of about 50 foods, at every time of day,
  // which the same seed makes alike each time.
  private func writeMadeUpFood(to file: URL) throws {
    var random = SeededGenerator(state: 2026)
    let queue = try DatabaseQueue(path: file.path(percentEncoded: false))
    try AppDatabase.migrator().migrate(queue, upTo: "v13")
    try queue.write { db in
      for number in 0..<460 {
        let food = "Food \(Int.random(in: 1...50, using: &random))"
        let name = [food, food.uppercased(), " \(food) "].randomElement(using: &random) ?? food
        let note = ["", "", "Open", "From \"Ann's\" shop"].randomElement(using: &random) ?? ""
        let flagged = Bool.random(using: &random)
        let refrigerated = Bool.random(using: &random)
        if number < 60 {
          try db.execute(
            literal: """
              INSERT INTO foodItem (name, notes, flagged, refrigerated)
              VALUES (\(name), \(note), \(flagged), \(refrigerated))
              """
          )
          let id = db.lastInsertedRowID
          for _ in 1...Int.random(in: 1...3, using: &random) {
            let date = Self.time(&random)
            try db.execute(
              literal: "INSERT INTO expirationDate (foodItemId, date) VALUES (\(id), \(date))"
            )
          }
        } else {
          let date = Self.time(&random)
          try db.execute(
            literal: """
              INSERT INTO finishedItem (name, notes, flagged, refrigerated, finishedDate)
              VALUES (\(name), \(note), \(flagged), \(refrigerated), \(date))
              """
          )
        }
      }
    }
    try queue.close()
  }
}

// The SplitMix64 generator.
private struct SeededGenerator: RandomNumberGenerator {
  var state: UInt64

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = state
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return mixed ^ (mixed >> 31)
  }
}
