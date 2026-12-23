// Copyright Justin Bishop, 2026

import Foundation
import GRDB

// Moves an older database to the current schema all at once or not at all. The migrations run on a
// copy, which takes the database's place only once every one has worked, so a failure, or the system
// stopping the app partway, leaves the person's food as it was. Another copy, from before the
// update, stays for 30 days.
struct DatabaseUpdate {
  // The update failed, and changed nothing.
  struct Failure: Error {
    let reason: any Error
  }

  private static let copyPrefix = "before-update-"
  private static let copyLifetime = 30.0 * 86_400

  let file: URL
  let migrator: DatabaseMigrator

  func run(now: Date) throws {
    let database = try DatabaseQueue(path: file.path(percentEncoded: false))
    guard try database.read({ db in try !migrator.hasCompletedMigrations(db) }) else {
      try database.close()
      return
    }
    let directory = file.deletingLastPathComponent()
    let updated = directory.appending(path: "updating.sqlite")
    let copy = directory.appending(
      path: "\(Self.copyPrefix)\(Int(now.timeIntervalSince1970)).sqlite"
    )
    do {
      // From an update the system stopped, or, for the copy, one in the same second.
      try Self.remove(updated)
      try Self.remove(copy)
      try database.copy(to: copy)
      try database.copy(to: updated)
      try database.close()
      let queue = try DatabaseQueue(path: updated.path(percentEncoded: false))
      try migrator.migrate(queue)
      try queue.close()
      try Self.replace(file, with: updated)
    } catch {
      // The database never changed, so its copies hold nothing more. One that can't be removed goes
      // the next time, and the update's own failure is what to report.
      for leftover in [updated, copy] {
        do { try Self.remove(leftover) } catch {}
      }
      throw Failure(reason: error)
    }
  }

  // Puts `updated` in the place of `file` in one step, which leaves one or the other there however it
  // ends. FileManager's replaceItemAt leaves neither for a moment, and stopping the app then would
  // have the next launch start an empty database.
  private static func replace(_ file: URL, with updated: URL) throws {
    let (new, old) = (updated.path(percentEncoded: false), file.path(percentEncoded: false))
    guard unsafe rename(new, old) == 0 else {
      throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
    }
  }

  static func deleteOldCopies(in directory: URL, now: Date) throws {
    let files = try FileManager.default.contentsOfDirectory(
      at: directory,
      includingPropertiesForKeys: nil
    )
    for file in files {
      let name = file.deletingPathExtension().lastPathComponent
      guard name.hasPrefix(copyPrefix), let made = Double(name.dropFirst(copyPrefix.count)),
        now.timeIntervalSince1970 - made > copyLifetime
      else { continue }
      try remove(file)
    }
  }

  // Removes a database with the journal that SQLite leaves beside one it was stopped from writing.
  private static func remove(_ database: URL) throws {
    try FileManager.default.removeItemIfPresent(at: database)
    let journal = URL(filePath: database.path(percentEncoded: false) + "-journal")
    try FileManager.default.removeItemIfPresent(at: journal)
  }
}
