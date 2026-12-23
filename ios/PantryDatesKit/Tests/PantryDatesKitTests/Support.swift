// Copyright Justin Bishop, 2026

import ClipArt
import Foundation
import GRDB
import Synchronization
import Testing

@testable import PantryDatesKit

// Runs `body` with a directory that it removes afterward.
@discardableResult
func withTemporaryDirectory<Result>(_ body: (URL) throws -> Result) throws -> Result {
  let directory = URL.temporaryDirectory.appending(path: "PantryDatesKitTests-\(UUID().uuidString)")
  defer { remove(directory) }
  return try body(directory)
}

func remove(_ directory: URL) {
  do {
    try FileManager.default.removeItemIfPresent(at: directory)
  } catch {
    Issue.record(error, "Could not remove \(directory)")
  }
}

// A day of December 2026.
func december(_ day: Int) -> CalendarDay { CalendarDay(year: 2026, month: 12, day: day) }

// The repository's folder.
let repository = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
  .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

// The shared clip art set, matched with `model`.
func sampleDrawings(model: any ArtModel = SampleArtModel()) throws -> Drawings {
  try Drawings(
    contentsOf: repository.appending(path: "Packages/ClipArt/catalog.json"),
    model: model
  )
}

// A database, drawings, and a reporter for one test, whose folder goes when the test ends.
final class Kitchen {
  let directory = URL.temporaryDirectory
    .appending(path: "PantryDatesKitTests-\(UUID().uuidString)")
  let database: AppDatabase
  let failures = RecordingReporter()
  let services: Services

  init(model: any ArtModel = SampleArtModel()) throws {
    database = try AppDatabase(directory: directory)
    services = Services(
      database: database,
      drawings: try sampleDrawings(model: model),
      reporter: failures
    )
  }

  deinit { remove(directory) }

  @discardableResult
  func add(
    _ name: String,
    note: String = "",
    flagged: Bool = false,
    place: Place = .pantry,
    drawing: ItemDraft.Drawing = .automatic(nil),
    _ days: CalendarDay...
  ) throws -> UUID {
    try database.add(
      ItemDraft(
        name: name,
        note: note,
        isFlagged: flagged,
        place: place,
        dates: days.map { ItemDraft.DraftDate(day: $0) },
        drawing: drawing
      )
    )
  }

  func finish(_ item: UUID, at time: Date = Date()) throws {
    for date in try self.item(item).dates {
      try database.finish(entry: date.id, at: time)
    }
  }

  var current: [CurrentItem] {
    get throws { try database.writer.read(AppDatabase.currentItems) }
  }

  var finished: [FinishedItem] {
    get throws { try database.writer.read(AppDatabase.finishedItems) }
  }

  func item(_ id: UUID) throws -> CurrentItem {
    try #require(try current.first { $0.id == id })
  }

  var foodNames: [String] {
    get throws {
      try database.writer.read { try String.fetchAll($0, sql: "SELECT name FROM food ORDER BY id") }
    }
  }

  func food(_ name: String) throws -> Food {
    try #require(try database.knownFoods().first { $0.food.name == name }).food
  }

  // Makes every later change to the database fail.
  func breakDatabase() throws {
    try database.writer.write { try $0.execute(sql: "PRAGMA query_only = 1") }
  }
}

final class RecordingReporter: FailureReporter {
  private let failures = Mutex<[AppFailure]>([])

  var reported: [AppFailure] { failures.withLock { $0 } }

  func report(_ failure: AppFailure, _ error: any Error) {
    failures.withLock { $0.append(failure) }
  }
}

extension CurrentItem {
  var days: [CalendarDay?] { dates.map(\.expiration.day) }
}
