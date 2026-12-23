// Copyright Justin Bishop, 2026

import Foundation
import GRDB
import Testing

@testable import PantryDatesKit

// Databases as the app's older versions left them, with made-up food.
struct MigrationTests {
  private static let losAngeles = TimeZone(identifier: "America/Los_Angeles") ?? .gmt

  // The files a folder holds.
  private func files(in directory: URL) throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false))
      .sorted()
  }

  // Writes a database that ran the migrations through `version`, then `statements`.
  private func write(
    _ version: String,
    to directory: URL,
    _ statements: String,
    arguments: StatementArguments = StatementArguments()
  ) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let path = directory.appending(path: "db.sqlite").path(percentEncoded: false)
    let old = try DatabaseQueue(path: path)
    try AppDatabase.migrator().migrate(old, upTo: version)
    try old.write { try $0.execute(sql: statements, arguments: arguments) }
    try old.close()
  }

  // Version 1.0 and the builds before it ran exactly these, so a later version may only add to them.
  @Test func keepsTheMigrationsThatShipped() {
    let shipped = (1...13).map { "v\($0)" }
    #expect(Array(AppDatabase.migrator().migrations.prefix(shipped.count)) == shipped)
  }

  // An evening time in Los Angeles is the next day in UTC, where the database kept it.
  @Test(
    arguments: [
      (
        "v1",
        """
        INSERT INTO pantryItem (name, expirationDate) VALUES
          ('Milk', '2026-12-10 01:30:00.000'), ('Rice', '2027-01-05 18:00:00.000')
        """, "", false, Place.pantry
      ),
      (
        "v5",
        """
        INSERT INTO pantryItem (name, expirationDate, flagged, notes, notificationSent) VALUES
          ('Milk', '2026-12-10 01:30:00.000', 1, 'Whole', 1),
          ('Rice', '2027-01-05 18:00:00.000', 0, '', 0)
        """, "Whole", true, .pantry
      ),
      (
        "v8",
        """
        INSERT INTO foodItem (name, expirationDate, flagged, notes, refrigerated) VALUES
          ('Milk', '2026-12-10 01:30:00.000', 1, 'Whole', 1),
          ('Rice', '2027-01-05 18:00:00.000', 0, '', 0)
        """, "Whole", true, .fridge
      ),
    ] as [(String, String, String, Bool, Place)]
  )
  func movesItemsFromBeforeThereWasHistory(
    version: String,
    statements: String,
    note: String,
    flagged: Bool,
    place: Place
  ) throws {
    try withTemporaryDirectory { directory in
      try write(version, to: directory, statements)

      let database = try AppDatabase(directory: directory, timeZone: Self.losAngeles)

      let items = try database.writer.read(AppDatabase.currentItems)
      #expect(items.map(\.food.name) == ["Milk", "Rice"])
      #expect(items.map(\.days) == [[december(9)], [CalendarDay(year: 2027, month: 1, day: 5)]])
      let milk = try #require(items.first)
      #expect(milk.note == note && milk.isFlagged == flagged && milk.place == place)
      #expect(try database.writer.read(AppDatabase.finishedItems).isEmpty)
    }
  }

  // The first version with a history kept only names and times in it, and v12 gave each a flag and
  // the fridge.
  @Test func movesTheFirstVersionsHistory() throws {
    try withTemporaryDirectory { directory in
      try write(
        "v11",
        to: directory,
        """
        INSERT INTO foodItem (name, expirationDate) VALUES ('Milk', '2026-12-10 01:30:00.000');
        INSERT INTO finishedItem (name, finishedDate) VALUES
          ('Milk', '2026-11-02 08:00:00.123'), ('Bread', '2026-11-01 08:00:00.000');
        """
      )

      let database = try AppDatabase(directory: directory, timeZone: Self.losAngeles)

      #expect(try database.writer.read(AppDatabase.currentItems).map(\.food.name) == ["Milk"])
      let finished = try database.writer.read(AppDatabase.finishedItems)
      #expect(finished.map(\.food.name) == ["Milk", "Bread"])
      #expect(finished.allSatisfy { $0.isFlagged && $0.place == .fridge && $0.expiration == nil })
      let times = try database.writer.read {
        try String.fetchAll(
          $0,
          sql: "SELECT finishedAt FROM entry WHERE finishedAt IS NOT NULL ORDER BY finishedAt"
        )
      }
      #expect(times == ["2026-11-01 08:00:00.000", "2026-11-02 08:00:00.123"])
    }
  }

  // Everything version 1.0 could hold: an item with several dates, two of one food, one without a
  // date, and finished items of one name whose notes, flags, and places differ.
  @Test func movesEverythingFromVersion1() throws {
    try withTemporaryDirectory { directory in
      try write(
        "v13",
        to: directory,
        """
        INSERT INTO foodItem (id, name, notes, flagged, refrigerated, symbolName) VALUES
          (3, 'Oat Milk', 'Open', 1, 1, 'milk'), (5, 'oat milk ', '', 0, 0, 'milk'),
          (8, 'Rice', 'Brown', 0, 0, 'wheat');
        INSERT INTO expirationDate (foodItemId, date) VALUES
          (3, '2027-03-01 07:59:59.999'), (3, '2026-12-10 01:30:00.000'),
          (5, '2026-12-10 08:00:00.000');
        INSERT INTO finishedItem (name, notes, flagged, refrigerated, finishedDate, symbolName)
        VALUES
          ('Bread', 'Rye', 1, 0, '2026-11-03 08:00:00.000', 'croissant'),
          ('bread', 'White', 0, 1, '2026-11-01 08:00:00.000', 'croissant'),
          ('OAT MILK', 'Vanilla', 0, 1, '2026-11-02 08:00:00.000', 'milk');
        """
      )

      let database = try AppDatabase(directory: directory, timeZone: Self.losAngeles)

      let items = try database.writer.read(AppDatabase.currentItems)
      #expect(items.map(\.food.name) == ["oat milk", "oat milk", "Rice"])
      #expect(items.map(\.note) == ["Open", "", "Brown"])
      #expect(items.map(\.isFlagged) == [true, false, false])
      #expect(items.map(\.place) == [.fridge, .pantry, .pantry])
      let february = CalendarDay(year: 2027, month: 2, day: 28)
      #expect(items.map(\.days) == [[december(9), february], [december(10)], [nil]])
      let finished = try database.writer.read(AppDatabase.finishedItems)
      #expect(finished.map(\.food.name) == ["Bread", "oat milk", "Bread"])
      #expect(finished.map(\.note) == ["Rye", "Vanilla", "White"])
      #expect(finished.map(\.isFlagged) == [true, false, false])
      #expect(finished.map(\.place) == [.pantry, .fridge, .fridge])
      // The app looks for each drawing again, and nobody chose one.
      let foods = try database.knownFoods().map(\.food)
      #expect(foods.map(\.name) == ["oat milk", "Bread", "Rice"])
      #expect(foods.allSatisfy { $0.drawing == nil && !$0.choseDrawing })
      let tables = try database.writer.read { db in
        try ["foodItem", "expirationDate", "finishedItem"].filter { try db.tableExists($0) }
      }
      #expect(tables.isEmpty)
    }
  }

  @Test func keepsACopyFromBeforeTheUpdateForThirtyDays() throws {
    try withTemporaryDirectory { directory in
      try write("v13", to: directory, "INSERT INTO foodItem (name) VALUES ('Milk')")
      let updated = Date(timeIntervalSince1970: 1_796_866_200)
      var database = try AppDatabase(directory: directory, now: updated)

      let copy = "before-update-1796866200.sqlite"
      #expect(try files(in: directory) == [copy, "db.sqlite"])
      let path = directory.appending(path: copy).path(percentEncoded: false)
      let old = try DatabaseQueue(path: path)
      #expect(
        try old.read { try String.fetchAll($0, sql: "SELECT name FROM foodItem") } == ["Milk"]
      )
      try old.close()

      // Later launches make no other.
      database = try AppDatabase(directory: directory, now: updated.addingTimeInterval(86_400))
      try database.deleteOldCopies(now: updated.addingTimeInterval(30 * 86_400))
      #expect(try files(in: directory) == [copy, "db.sqlite"])
      try database.deleteOldCopies(now: updated.addingTimeInterval(30 * 86_400 + 1))
      #expect(try files(in: directory) == ["db.sqlite"])
      #expect(try database.writer.read(AppDatabase.currentItems).count == 1)
    }
  }

  @Test func aNewDatabaseMakesNoCopy() throws {
    try withTemporaryDirectory { directory in
      _ = try AppDatabase(directory: directory)
      #expect(try files(in: directory) == ["db.sqlite"])
    }
  }

  // The first date reads, so the update fails after it has moved some of the food.
  @Test func aFailedUpdateChangesNothing() throws {
    try withTemporaryDirectory { directory in
      try write(
        "v11",
        to: directory,
        """
        INSERT INTO foodItem (name, expirationDate) VALUES
          ('Milk', '2026-12-10 01:30:00.000'), ('Rice', 'someday')
        """
      )
      let file = directory.appending(path: "db.sqlite")
      let before = try Data(contentsOf: file)

      for _ in 1...2 {
        #expect(throws: DatabaseUpdate.Failure.self) { try AppDatabase(directory: directory) }
        #expect(try Data(contentsOf: file) == before)
        #expect(try files(in: directory) == ["db.sqlite"])
      }

      // Once whatever stopped it is gone, the next launch updates it.
      let queue = try DatabaseQueue(path: file.path(percentEncoded: false))
      try queue.write { db in
        try db.execute(
          sql: "UPDATE foodItem SET expirationDate = '2027-01-05 18:00:00.000' WHERE name = 'Rice'"
        )
      }
      try queue.close()
      let database = try AppDatabase(directory: directory)
      #expect(try database.writer.read(AppDatabase.currentItems).count == 2)
    }
  }

  // The system can stop the app in the middle of an update, which leaves the copy it was changing.
  @Test func anUpdateThatWasStoppedStartsOver() throws {
    try withTemporaryDirectory { directory in
      try write("v13", to: directory, "INSERT INTO foodItem (name) VALUES ('Milk')")
      for leftover in ["updating.sqlite", "updating.sqlite-journal"] {
        try Data("half".utf8).write(to: directory.appending(path: leftover))
      }

      let database = try AppDatabase(directory: directory)

      #expect(try database.writer.read(AppDatabase.currentItems).map(\.food.name) == ["Milk"])
      #expect(try files(in: directory).count == 2)
    }
  }
}
