// Copyright Justin Bishop, 2026

import Foundation
import GRDB

// An entry with its food, as both lists read it.
private struct EntryRow: Decodable, FetchableRecord {
  let id: Int64
  let itemId: String
  let note: String
  let flagged: Bool
  let place: Place
  let expires: CalendarDay?
  let finishedAt: Date?
  let foodId: Int64
  let name: String
  let drawing: String?
  let choseDrawing: Bool

  static let selection: SQL = """
    SELECT entry.*, food.name, food.drawing, food.choseDrawing
    FROM entry JOIN food ON food.id = entry.foodId
    """

  var food: Food { Food(id: foodId, name: name, drawing: drawing, choseDrawing: choseDrawing) }
}

// MARK: - The lists

extension AppDatabase {
  enum Failure: Error {
    case malformedItem
    // The item was finished or deleted while something else, such as another window, had it open.
    case itemGone
  }

  // The items in the pantry and fridge, the soonest to expire first, and any without a date last.
  static func currentItems(_ db: Database) throws -> [CurrentItem] {
    let rows = try SQLRequest<EntryRow>(
      literal: """
        \(EntryRow.selection) WHERE entry.finishedAt IS NULL
        ORDER BY entry.expires IS NULL, entry.expires, food.matchName, entry.id
        """
    )
    .fetchAll(db)
    // The dictionary keeps each item's rows in order, and an item goes where its first row is.
    let grouped = Dictionary(grouping: rows, by: \.itemId)
    var seen: Set<String> = []
    return try rows.filter { seen.insert($0.itemId).inserted }
      .map { first in
        guard let id = UUID(uuidString: first.itemId) else { throw Failure.malformedItem }
        return CurrentItem(
          id: id,
          food: first.food,
          note: first.note,
          isFlagged: first.flagged,
          place: first.place,
          dates: (grouped[first.itemId] ?? [])
            .map { row in
              CurrentItem.ExpirationDate(id: row.id, expiration: Expiration(row.expires))
            }
        )
      }
  }

  // The finished items, the last finished first.
  static func finishedItems(_ db: Database) throws -> [FinishedItem] {
    let rows = try SQLRequest<EntryRow>(
      literal: """
        \(EntryRow.selection) WHERE entry.finishedAt IS NOT NULL
        ORDER BY entry.finishedAt DESC, entry.id DESC
        """
    )
    .fetchAll(db)
    return rows.compactMap { row in
      guard let finishedAt = row.finishedAt else { return nil }
      var expiration: Expiration?
      if let day = row.expires { expiration = Expiration(day) }
      return FinishedItem(
        id: row.id,
        food: row.food,
        note: row.note,
        isFlagged: row.flagged,
        place: row.place,
        expiration: expiration,
        finishedAt: finishedAt
      )
    }
  }

  // Calls `onChange` with what `fetch` finds, at once and after each change, until the result goes.
  @MainActor
  func observe<Value: Sendable & Equatable>(
    _ fetch: @escaping @Sendable (Database) throws -> Value,
    onError: @escaping @MainActor (any Error) -> Void,
    onChange: @escaping @MainActor (Value) -> Void
  ) -> AnyDatabaseCancellable {
    ValueObservation.tracking(fetch).removeDuplicates()
      .start(in: writer, scheduling: .immediate, onError: onError, onChange: onChange)
  }
}

// MARK: - Changes

extension AppDatabase {
  @discardableResult
  func add(_ draft: ItemDraft) throws -> UUID {
    let item = UUID()
    try writer.write { db in
      let food = try Self.food(for: draft, in: db)
      for date in draft.dates {
        try Self.insert(date, of: item, food: food, draft: draft, in: db)
      }
      try Self.recordAddition(of: item, food: food, place: draft.place, in: db)
    }
    return item
  }

  // Saves a form over the item it opened, without the entries it removed. An entry that was finished
  // or added elsewhere meanwhile keeps its date.
  func update(_ item: UUID, to draft: ItemDraft, removing removed: [Int64]) throws {
    try writer.write { db in
      // What the item was, which its current entries share.
      let earlier = try SQLRequest<Int64>(
        literal: """
          SELECT foodId FROM entry WHERE itemId = \(item.uuidString) AND finishedAt IS NULL LIMIT 1
          """
      )
      .fetchOne(db)
      guard let earlier else { throw Failure.itemGone }
      let food = try Self.food(for: draft, in: db)
      try db.execute(
        literal: """
          UPDATE entry
          SET foodId = \(food), note = \(draft.note), flagged = \(draft.isFlagged),
            place = \(draft.place)
          WHERE itemId = \(item.uuidString) AND finishedAt IS NULL
          """
      )
      for date in draft.dates {
        if let entry = date.entry {
          try db.execute(
            literal: """
              UPDATE entry SET expires = \(date.day) WHERE id = \(entry) AND finishedAt IS NULL
              """
          )
        } else {
          try Self.insert(date, of: item, food: food, draft: draft, in: db)
        }
      }
      try db.execute(
        literal: "DELETE FROM entry WHERE id IN \(removed) AND finishedAt IS NULL"
      )
      try Self.recordAddition(of: item, food: food, place: draft.place, in: db)
      if earlier != food { try Self.dropAddition(of: item, food: earlier, in: db) }
    }
  }

  func setFlagged(_ flagged: Bool, item: UUID) throws {
    try writer.write { db in
      try db.execute(
        literal: """
          UPDATE entry SET flagged = \(flagged)
          WHERE itemId = \(item.uuidString) AND finishedAt IS NULL
          """
      )
    }
  }

  // Finishes one date of an item, which moves it to the finished items as it is now.
  func finish(entry: Int64, at now: Date = Date()) throws {
    try writer.write { db in
      try db.execute(
        literal: "UPDATE entry SET finishedAt = \(now) WHERE id = \(entry) AND finishedAt IS NULL"
      )
    }
  }

  // Deletes an entry, whether one of an item's dates or a finished item. Its food stays, to suggest.
  func delete(entry: Int64) throws {
    try writer.write { db in
      try db.execute(literal: "DELETE FROM entry WHERE id = \(entry)")
    }
  }

  // Deletes what is left of an item, and none of it that was finished. Its food stays, to suggest.
  func delete(item: UUID) throws {
    try writer.write { db in
      try db.execute(
        literal: "DELETE FROM entry WHERE itemId = \(item.uuidString) AND finishedAt IS NULL"
      )
    }
  }

  private static func insert(
    _ date: ItemDraft.DraftDate,
    of item: UUID,
    food: Int64,
    draft: ItemDraft,
    in db: Database
  ) throws {
    try db.execute(
      literal: """
        INSERT INTO entry (itemId, foodId, note, flagged, place, expires)
        VALUES (
          \(item.uuidString), \(food), \(draft.note), \(draft.isFlagged), \(draft.place),
          \(date.day)
        )
        """
    )
  }

  // The row of the food a draft names, made if it is new, named as the draft writes it, and with the
  // draft's drawing.
  private static func food(for draft: ItemDraft, in db: Database) throws -> Int64 {
    let matchName = FoodName.matching(draft.name)
    try db.execute(
      literal: """
        INSERT INTO food (name, matchName) VALUES (\(FoodName.trimmed(draft.name)), \(matchName))
        ON CONFLICT (matchName) DO UPDATE SET name = excluded.name
        """
    )
    guard
      let food = try SQLRequest<Int64>(
        literal: "SELECT id FROM food WHERE matchName = \(matchName)"
      )
      .fetchOne(db)
    else { throw Failure.malformedItem }
    switch draft.drawing {
    case .chosen(let key):
      try db.execute(
        literal: "UPDATE food SET drawing = \(key), choseDrawing = 1 WHERE id = \(food)"
      )
    case .automatic(let pick?):
      try save(pick, for: food, in: db)
    case .automatic(nil):
      break
    }
    return food
  }

  // Records that an item was added as a food, and where.
  private static func recordAddition(
    of item: UUID,
    food: Int64,
    place: Place,
    in db: Database
  ) throws {
    try db.execute(
      literal: """
        INSERT INTO addition (itemId, foodId, place)
        VALUES (\(item.uuidString), \(food), \(place))
        ON CONFLICT (itemId, foodId) DO UPDATE SET place = excluded.place
        """
    )
  }

  // Stops counting an item as the food it was before a rename, unless some of it was finished under
  // that name. When no item was added as that food, such as a misspelled one, the food goes too.
  private static func dropAddition(of item: UUID, food: Int64, in db: Database) throws {
    try db.execute(
      literal: """
        DELETE FROM addition WHERE itemId = \(item.uuidString) AND foodId = \(food)
          AND foodId NOT IN (SELECT foodId FROM entry WHERE itemId = \(item.uuidString))
        """
    )
    try db.execute(
      literal: "DELETE FROM food WHERE id = \(food) AND id NOT IN (SELECT foodId FROM addition)"
    )
  }
}

// MARK: - Foods

extension AppDatabase {
  // Every food ever added, even one whose entries were all deleted, the most often added first, then
  // the last added.
  func knownFoods() throws -> [KnownFood] {
    try writer.read { db in
      let rows = try SQLRequest<KnownFoodRow>(
        literal: """
          SELECT food.*, (
            SELECT place FROM addition WHERE foodId = food.id ORDER BY id DESC LIMIT 1
          ) AS place, EXISTS (SELECT * FROM entry WHERE foodId = food.id) AS isListed
          FROM food JOIN addition ON addition.foodId = food.id
          GROUP BY food.id
          ORDER BY COUNT(*) DESC, MAX(addition.id) DESC
          """
      )
      .fetchAll(db)
      return rows.map { row in
        KnownFood(
          food: Food(
            id: row.id,
            name: row.name,
            drawing: row.drawing,
            choseDrawing: row.choseDrawing
          ),
          place: row.place,
          isListed: row.isListed
        )
      }
    }
  }

  // Forgets a food that neither list has, and so stops suggesting it.
  func forget(_ food: Int64) throws {
    try writer.write { db in
      try db.execute(
        literal: "DELETE FROM food WHERE id = \(food) AND id NOT IN (SELECT foodId FROM entry)"
      )
    }
  }

  private struct KnownFoodRow: Decodable, FetchableRecord {
    let id: Int64
    let name: String
    let drawing: String?
    let choseDrawing: Bool
    let place: Place
    let isListed: Bool
  }

  // A food whose drawing the app has yet to look for in a clip art set.
  struct UndrawnFood: Decodable, Equatable, Sendable, FetchableRecord {
    let id: Int64
    let name: String
  }

  // Those in the pantry or fridge first, then the last added, and those in neither list last.
  static func undrawnFoods(_ db: Database, catalog: String) throws -> [UndrawnFood] {
    try SQLRequest<UndrawnFood>(
      literal: """
        SELECT food.id, food.name FROM food LEFT JOIN entry ON entry.foodId = food.id
        WHERE NOT food.choseDrawing AND food.drawingCatalog IS NOT \(catalog)
        GROUP BY food.id
        ORDER BY MAX(entry.id IS NOT NULL AND entry.finishedAt IS NULL) DESC, MAX(entry.id) DESC
        """
    )
    .fetchAll(db)
  }

  func save(_ pick: DrawingPick, for food: Int64) throws {
    try writer.write { db in try Self.save(pick, for: food, in: db) }
  }

  // Saves the app's pick for a food unless a person chose a drawing. When this set has no match, a
  // drawing from an earlier set stays.
  private static func save(_ pick: DrawingPick, for food: Int64, in db: Database) throws {
    try db.execute(
      literal: """
        UPDATE food
        SET drawing = COALESCE(\(pick.key), drawing), drawingCatalog = \(pick.catalog)
        WHERE id = \(food) AND NOT choseDrawing
        """
    )
  }
}
