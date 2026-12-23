// Copyright Justin Bishop, 2026

import Foundation
import Testing

@testable import PantryDatesKit

// Runs `body` with a directory that it removes afterward.
@discardableResult
func withTemporaryDirectory<Result>(_ body: (URL) throws -> Result) throws -> Result {
  let directory = URL.temporaryDirectory.appending(path: "PantryDatesKitTests-\(UUID().uuidString)")
  defer { remove(directory) }
  return try body(directory)
}

private func remove(_ directory: URL) {
  guard FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)) else {
    return
  }
  do {
    try FileManager.default.removeItem(at: directory)
  } catch {
    Issue.record(error, "Could not remove \(directory)")
  }
}

// Noon UTC on a day of December 2026.
func december(_ day: Int) -> Date {
  Date(timeIntervalSince1970: 1_796_083_200 + Double(day - 1) * 86_400)
}

extension AppDatabase {
  // What the current items' screen shows now, soonest to expire first.
  func currentItems() async throws -> [FoodItemInfo] {
    for try await items in observeAllItemInfos() { return items }
    return []
  }

  // What the finished items' screen shows now, last finished first.
  func finishedItems() async throws -> [FinishedItem] {
    for try await items in observeAllFinishedItems() { return items }
    return []
  }
}
