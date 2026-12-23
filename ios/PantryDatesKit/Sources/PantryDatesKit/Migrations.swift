// Copyright Justin Bishop, 2026

import Foundation
import GRDB

extension AppDatabase {
  // The schema's history. Once a build that ran a migration ships, that migration never changes, so
  // a new one goes at the end. `timeZone` is the phone's, where old times become days.
  static func migrator(timeZone: TimeZone = .current) -> DatabaseMigrator {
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

    // One row for each food, each time one was added, and each expiration date, in place of current
    // and finished items
    migrator.registerMigration("v14") { db in
      try db.create(table: "food") { t in
        t.autoIncrementedPrimaryKey("id")
        t.column("name", .text).notNull()
        // The name as `FoodName.matching` gives it, which says whether two foods are the same.
        t.column("matchName", .text).notNull().unique()
        // The drawing's key, and whether a person chose it.
        t.column("drawing", .text)
        t.column("choseDrawing", .boolean).notNull().defaults(to: false)
        // The clip art set the app last looked for a drawing in, or null before it has.
        t.column("drawingCatalog", .text)
      }
      try db.create(table: "entry") { t in
        t.autoIncrementedPrimaryKey("id")
        // Current entries with the same item are one item's dates, and alike in all but the date.
        t.column("itemId", .text).notNull().indexed()
        t.belongsTo("food", onDelete: .restrict).notNull()
        t.column("note", .text).notNull()
        t.column("flagged", .boolean).notNull()
        t.column("place", .text).notNull().check(sql: "place IN ('pantry', 'fridge')")
        // A calendar day, or null for food finished before the app kept it.
        t.column("expires", .text)
        // Null while the food is in the pantry or fridge.
        t.column("finishedAt", .datetime)
      }
      // Each item, as each food it was added as and where, which the suggestions come from. It stays
      // when the item's entries are deleted.
      try db.create(table: "addition") { t in
        t.autoIncrementedPrimaryKey("id")
        t.column("itemId", .text).notNull()
        t.belongsTo("food", onDelete: .cascade).notNull()
        t.column("place", .text).notNull().check(sql: "place IN ('pantry', 'fridge')")
        t.uniqueKey(["itemId", "foodId"])
      }
      try OldItems.move(in: db, timeZone: timeZone)
      try db.execute(
        sql: """
          INSERT INTO addition (itemId, foodId, place)
          SELECT itemId, foodId, place FROM entry GROUP BY itemId, foodId ORDER BY MIN(id)
          """
      )
      try db.drop(table: "expirationDate")
      try db.drop(table: "foodItem")
      try db.drop(table: "finishedItem")
    }

    return migrator
  }
}

// Moves what v13 held into v14's tables. It reads rows as Decodable types, which throw on a value
// they can't read, where GRDB's subscripts would crash.
private enum OldItems {
  struct Finished: Decodable, FetchableRecord {
    let name: String
    let notes: String
    let flagged: Bool
    let refrigerated: Bool
    let finishedDate: Date
  }

  struct Current: Decodable, FetchableRecord {
    let id: Int64
    let name: String
    let notes: String
    let flagged: Bool
    let refrigerated: Bool
    // Null for an item without dates, which version 1 never made.
    let date: Date?
  }

  // Finished items go first, so that a later entry was added later, and a food's name is as it was
  // last written.
  static func move(in db: Database, timeZone: TimeZone) throws {
    let finished = try Finished.fetchAll(
      db,
      sql: "SELECT * FROM finishedItem ORDER BY finishedDate, id"
    )
    for item in finished {
      try add(
        item: UUID(),
        name: item.name,
        note: item.notes,
        flagged: item.flagged,
        refrigerated: item.refrigerated,
        expires: nil,
        finishedAt: item.finishedDate,
        in: db
      )
    }
    let current = try Current.fetchAll(
      db,
      sql: """
        SELECT foodItem.*, expirationDate.date FROM foodItem
        LEFT JOIN expirationDate ON expirationDate.foodItemId = foodItem.id
        ORDER BY foodItem.id, expirationDate.date, expirationDate.id
        """
    )
    var items: [Int64: UUID] = [:]
    for date in current {
      let item = items[date.id] ?? UUID()
      items[date.id] = item
      var expires: CalendarDay?
      if let time = date.date { expires = CalendarDay(time, in: timeZone) }
      try add(
        item: item,
        name: date.name,
        note: date.notes,
        flagged: date.flagged,
        refrigerated: date.refrigerated,
        expires: expires,
        finishedAt: nil,
        in: db
      )
    }
  }

  private static func add(
    item: UUID,
    name: String,
    note: String,
    flagged: Bool,
    refrigerated: Bool,
    expires: CalendarDay?,
    finishedAt: Date?,
    in db: Database
  ) throws {
    let matchName = FoodName.matching(name)
    try db.execute(
      literal: """
        INSERT INTO food (name, matchName) VALUES (\(FoodName.trimmed(name)), \(matchName))
        ON CONFLICT (matchName) DO UPDATE SET name = excluded.name
        """
    )
    let place = refrigerated ? "fridge" : "pantry"
    try db.execute(
      literal: """
        INSERT INTO entry (itemId, foodId, note, flagged, place, expires, finishedAt)
        SELECT \(item.uuidString), id, \(note), \(flagged), \(place), \(expires), \(finishedAt)
        FROM food WHERE matchName = \(matchName)
        """
    )
  }
}
