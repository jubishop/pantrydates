// Copyright Justin Bishop, 2026

import Foundation
import GRDB

// The food in the pantry and fridge, and the food already finished, in a local database. The schema
// changes only through migrations that `migrator` registers in order: once a build that ran a
// migration ships, that migration never changes.
public struct AppDatabase: Sendable {
  let writer: any DatabaseWriter
  private let file: URL

  // Opens the database in `directory`, creating the directory and the database as needed, and
  // migrates it to the current schema.
  public init(directory: URL) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    file = directory.appending(path: "db.sqlite")
    let queue = try DatabaseQueue(path: file.path(percentEncoded: false))
    try Self.migrator.migrate(queue)
    writer = queue
  }

  // Copies the database's file into `directory`, in place of the last copy, for the person to
  // share, and returns the copy.
  public func export(to directory: URL) throws -> URL {
    let copy = directory.appending(path: "pantrydates.sqlite")
    if FileManager.default.fileExists(atPath: copy.path(percentEncoded: false)) {
      try FileManager.default.removeItem(at: copy)
    }
    try FileManager.default.copyItem(at: file, to: copy)
    return copy
  }

  static var migrator: DatabaseMigrator {
    var migrator = DatabaseMigrator()

    #if DEBUG
    migrator.eraseDatabaseOnSchemaChange = true
    #endif

    migrator.registerMigration("v1") { db in
      try db.create(table: "pantryItem") { t in
        t.autoIncrementedPrimaryKey("id")
        t.column("name", .text).notNull()
        t.column("expirationDate", .datetime).notNull()
      }
    }

    migrator.registerMigration("v2") { db in
      try db.alter(table: "pantryItem") { t in
        t.add(column: "flagged", .boolean).notNull().defaults(to: false)
      }
    }

    migrator.registerMigration("v3") { db in
      try db.alter(table: "pantryItem") { t in
        t.add(column: "notificationDate", .datetime)
      }
    }

    migrator.registerMigration("v4") { db in
      try db.alter(table: "pantryItem") { t in
        t.add(column: "notificationSent", .boolean).notNull().defaults(to: false)
      }
    }

    migrator.registerMigration("v5") { db in
      try db.alter(table: "pantryItem") { t in
        t.add(column: "notes", .text).notNull().defaults(to: "")
      }
    }

    migrator.registerMigration("v6") { db in
      try db.rename(table: "pantryItem", to: "foodItem")
    }

    migrator.registerMigration("v7") { db in
      try db.alter(table: "foodItem") { t in
        t.add(column: "refrigerated", .boolean).notNull().defaults(to: false)
      }
    }

    migrator.registerMigration("v8") { db in
      try db.alter(table: "foodItem") { t in
        t.add(column: "symbolName", .text).notNull().defaults(to: "fork.knife")
      }
    }

    // Migrate from SF Symbols to Lucide icons
    migrator.registerMigration("v9") { db in
      try db.execute(sql: "UPDATE foodItem SET symbolName = 'utensils'")
    }

    // Remove notification columns
    migrator.registerMigration("v10") { db in
      try db.alter(table: "foodItem") { t in
        t.drop(column: "notificationDate")
        t.drop(column: "notificationSent")
      }
    }

    migrator.registerMigration("v11") { db in
      try db.create(table: "finishedItem") { t in
        t.autoIncrementedPrimaryKey("id")
        t.column("name", .text).notNull()
        t.column("finishedDate", .datetime).notNull()
      }
    }

    migrator.registerMigration("v12") { db in
      try db.alter(table: "finishedItem") { t in
        t.add(column: "notes", .text).notNull().defaults(to: "")
        t.add(column: "flagged", .boolean).notNull().defaults(to: false)
        t.add(column: "refrigerated", .boolean)
          .notNull().defaults(to: false)
        t.add(column: "symbolName", .text)
          .notNull().defaults(to: "utensils")
      }
      try db.execute(
        sql: """
          UPDATE finishedItem
          SET refrigerated = 1, flagged = 1
          """
      )
    }

    // Move expirationDate to separate table
    migrator.registerMigration("v13") { db in
      try db.create(table: "expirationDate") { t in
        t.autoIncrementedPrimaryKey("id")
        t.belongsTo("foodItem", onDelete: .cascade).notNull()
        t.column("date", .datetime).notNull()
      }

      try db.execute(
        sql: """
          INSERT INTO expirationDate (foodItemId, date)
          SELECT id, expirationDate FROM foodItem
          """
      )

      try db.alter(table: "foodItem") { t in
        t.drop(column: "expirationDate")
      }
    }

    return migrator
  }
}

// MARK: - Food Items

extension AppDatabase {
  public func observeAllItemInfos() -> some AsyncSequence<[FoodItemInfo], any Error> {
    let observation = ValueObservation.tracking { db in
      let request = FoodItem.including(all: FoodItem.expirationDates)
      var infos = try FoodItemInfo.fetchAll(db, request)
      infos.sort { a, b in
        let aDate = a.mostImminentDate ?? .distantFuture
        let bDate = b.mostImminentDate ?? .distantFuture
        return aDate < bDate
      }
      return infos
    }
    return observation.values(in: writer)
  }

  @discardableResult
  public func saveItem(_ item: inout FoodItem) throws -> Int64 {
    try writer.write { db in
      try item.save(db)
    }
    guard let id = item.id else {
      fatalError("ID should always be set after successful save")
    }
    return id
  }

  @discardableResult
  public func saveNewItem(
    _ item: inout FoodItem,
    expirationDates: [Date]
  ) throws -> Int64 {
    try writer.write { db in
      try item.save(db)
      guard let id = item.id else {
        fatalError(
          "ID should always be set after successful save"
        )
      }
      for date in expirationDates {
        var expDate = ExpirationDate(
          foodItemId: id,
          date: date
        )
        try expDate.insert(db)
      }
      return id
    }
  }

  public func deleteItem(_ item: FoodItem) throws {
    try writer.write { db in
      _ = try item.delete(db)
    }
  }

  public func deleteItem(id: Int64) throws {
    try writer.write { db in
      _ = try FoodItem.deleteOne(db, key: id)
    }
  }

  public func toggleFlagged(id: Int64) throws {
    try writer.write { db in
      if var item = try FoodItem.fetchOne(db, key: id) {
        item.flagged.toggle()
        try item.update(db)
      }
    }
  }

  public func updateSymbol(id: Int64, symbolName: String) throws {
    try writer.write { db in
      if var item = try FoodItem.fetchOne(db, key: id) {
        item.symbolName = symbolName
        try item.update(db)
      }
    }
  }

  public func finishItemDate(_ info: FoodItemInfo) throws {
    try finishItemDate(
      info,
      expirationDate: info.sortedDates.first
    )
  }

  public func finishItemDate(
    _ info: FoodItemInfo,
    expirationDate: ExpirationDate?
  ) throws {
    try writer.write { db in
      var finished = FinishedItem(
        name: info.foodItem.name,
        notes: info.foodItem.notes,
        finishedDate: Date(),
        flagged: info.foodItem.flagged,
        refrigerated: info.foodItem.refrigerated,
        symbolName: info.foodItem.symbolName
      )
      try finished.insert(db)

      if info.expirationDates.count <= 1 {
        _ = try info.foodItem.delete(db)
      } else if let target = expirationDate {
        _ = try target.delete(db)
      }
    }
  }
}

// MARK: - Expiration Dates

extension AppDatabase {
  @discardableResult
  public func addExpirationDate(foodItemId: Int64, date: Date) throws -> ExpirationDate {
    try writer.write { db in
      var expDate = ExpirationDate(foodItemId: foodItemId, date: date)
      try expDate.insert(db)
      return expDate
    }
  }

  public func updateExpirationDate(_ expirationDate: ExpirationDate) throws {
    try writer.write { db in
      try expirationDate.update(db)
    }
  }

  public func deleteExpirationDate(_ expirationDate: ExpirationDate) throws {
    try writer.write { db in
      _ = try expirationDate.delete(db)
    }
  }
}

// MARK: - Finished Items

extension AppDatabase {
  public func fetchDistinctFinishedNames() throws -> [String] {
    try writer.read { db in
      try String.fetchAll(
        db,
        sql: """
          SELECT name FROM finishedItem
          GROUP BY name
          ORDER BY MAX(finishedDate) DESC
          """
      )
    }
  }

  public func deleteFinishedItem(_ item: FinishedItem) throws {
    try writer.write { db in
      _ = try item.delete(db)
    }
  }

  public func observeAllFinishedItems() -> some AsyncSequence<[FinishedItem], any Error> {
    let observation = ValueObservation.tracking { db in
      try FinishedItem
        .order(Column("finishedDate").desc)
        .fetchAll(db)
    }
    return observation.values(in: writer)
  }
}
