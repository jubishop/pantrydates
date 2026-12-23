// Copyright Justin Bishop, 2026

import Foundation
import GRDB

// The food in the pantry and fridge, and the food already finished, in a local database. Its schema
// changes only through `migrator`.
public struct AppDatabase: Sendable {
  let writer: any DatabaseWriter
  private let directory: URL

  // Opens the database in `directory`, creating both as needed. One from an older version of the app
  // moves to the current schema first, as `DatabaseUpdate` does it, or stays as it is when that
  // throws `DatabaseUpdate.Failure`.
  public init(directory: URL, timeZone: TimeZone = .current, now: Date = Date()) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let file = directory.appending(path: "db.sqlite")
    let migrator = Self.migrator(timeZone: timeZone)
    if FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) {
      try DatabaseUpdate(file: file, migrator: migrator).run(now: now)
    }
    let queue = try DatabaseQueue(path: file.path(percentEncoded: false))
    try migrator.migrate(queue)
    writer = queue
    self.directory = directory
  }

  // Writes a copy of the database into `directory`, in place of the last copy there, for the person
  // to share, and returns it.
  public func export(to directory: URL) throws -> URL {
    let copy = directory.appending(path: "pantrydates.sqlite")
    try FileManager.default.removeItemIfPresent(at: copy)
    try writer.copy(to: copy)
    return copy
  }

  // Deletes the copies that updates to a new schema made more than 30 days ago.
  public func deleteOldCopies(now: Date = Date()) throws {
    try DatabaseUpdate.deleteOldCopies(in: directory, now: now)
  }
}

extension DatabaseReader {
  func copy(to file: URL) throws {
    let copy = try DatabaseQueue(path: file.path(percentEncoded: false))
    try backup(to: copy)
    try copy.close()
  }
}

extension FileManager {
  func removeItemIfPresent(at url: URL) throws {
    guard fileExists(atPath: url.path(percentEncoded: false)) else { return }
    try removeItem(at: url)
  }
}
