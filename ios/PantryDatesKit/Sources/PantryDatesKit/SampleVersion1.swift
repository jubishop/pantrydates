// Copyright Justin Bishop, 2026

import Foundation
import GRDB

// The database that version 1.0 left on a phone, with made-up food whose dates are near today, for
// UI tests.
enum SampleVersion1 {
  static func write(to directory: URL, breaksADate: Bool = false, now: Date = Date()) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let file = directory.appending(path: "db.sqlite")
    let queue = try DatabaseQueue(path: file.path(percentEncoded: false))
    try AppDatabase.migrator().migrate(queue, upTo: "v13")
    try queue.write { db in
      for item in items {
        try db.execute(
          literal: """
            INSERT INTO foodItem (name, notes, flagged, refrigerated)
            VALUES (\(item.name), \(item.note), \(item.flagged), \(item.refrigerated))
            """
        )
        let id = db.lastInsertedRowID
        for days in item.days {
          let date = now.addingTimeInterval(Double(days) * 86_400)
          try db.execute(
            literal: "INSERT INTO expirationDate (foodItemId, date) VALUES (\(id), \(date))"
          )
        }
      }
      for item in finished {
        let date = now.addingTimeInterval(Double(item.days[0]) * 86_400)
        try db.execute(
          literal: """
            INSERT INTO finishedItem (name, notes, flagged, refrigerated, finishedDate)
            VALUES (
              \(item.name), \(item.note), \(item.flagged), \(item.refrigerated), \(date)
            )
            """
        )
      }
      if breaksADate { try db.execute(sql: "UPDATE expirationDate SET date = 'someday'") }
    }
    try queue.close()
  }

  private struct Item {
    let name: String
    var note = ""
    var flagged = false
    var refrigerated = false
    // Days from now: the dates a current item expires, or the one a finished item was finished.
    let days: [Int]
  }

  private static let items = [
    Item(name: "Rice", note: "Brown", days: [400]),
    Item(name: "Crackers", days: [-3]),
    Item(name: "Oat Milk", note: "Unsweetened", flagged: true, refrigerated: true, days: [1, 9]),
    Item(name: "Yogurt", refrigerated: true, days: [4]),
  ]

  private static let finished = [
    Item(name: "Bread", days: [-1]),
    Item(name: "Oatmeal", note: "Steel cut", days: [-2]),
    Item(name: "Bread", note: "Rye", flagged: true, days: [-40]),
  ]
}
