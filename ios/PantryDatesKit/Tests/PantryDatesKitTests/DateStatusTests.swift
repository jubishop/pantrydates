// Copyright Justin Bishop, 2026

import Foundation
import Testing

@testable import PantryDatesKit

struct DateStatusTests {
  // Days from today, at the first and last seconds of the day.
  private static func times(_ days: Int) throws -> [Date] {
    let calendar = Calendar.current
    let day = try #require(calendar.date(byAdding: .day, value: days, to: now))
    let start = calendar.startOfDay(for: day)
    let next = try #require(calendar.date(byAdding: .day, value: 1, to: start))
    return [start, next.addingTimeInterval(-1)]
  }

  private static let now = december(9)

  @Test(
    arguments: [
      (-1, true, true, false), (0, false, true, false), (1, false, false, true),
      (6, false, false, true), (7, false, false, false),
    ]
  )
  func sortsDatesByWholeDays(days: Int, past: Bool, expired: Bool, soon: Bool) throws {
    for date in try Self.times(days) {
      #expect(isPastExpired(date, now: Self.now) == past)
      #expect(isExpired(date, now: Self.now) == expired)
      #expect(isExpiringSoon(date, now: Self.now) == soon)
    }
  }
}
