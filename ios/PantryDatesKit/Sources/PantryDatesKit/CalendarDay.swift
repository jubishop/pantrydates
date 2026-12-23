// Copyright Justin Bishop, 2026

import Foundation
import GRDB

// A day on the calendar, such as the one food expires on, with no time or time zone, so it is the
// same day wherever the phone goes. The database holds it as text, such as `2026-12-09`, whose order
// is the days' order.
public struct CalendarDay: Hashable, Comparable, Decodable, Sendable, DatabaseValueConvertible {
  public let year: Int
  public let month: Int
  public let day: Int

  public init(year: Int, month: Int, day: Int) {
    self.year = year
    self.month = month
    self.day = day
  }

  // The day it is in `timeZone` at `date`.
  public init(_ date: Date, in timeZone: TimeZone = .current) {
    let parts = Self.calendar(in: timeZone).dateComponents([.year, .month, .day], from: date)
    guard let year = parts.year, let month = parts.month, let day = parts.day else {
      fatalError("A date has no year, month, or day")
    }
    self.init(year: year, month: month, day: day)
  }

  public static var today: CalendarDay { CalendarDay(Date()) }

  // Noon on this day in `timeZone`, for the system's date pickers and formats, which take a time.
  // Every day has a noon everywhere, while a clock change can skip midnight.
  public func noon(in timeZone: TimeZone = .current) -> Date {
    let parts = DateComponents(year: year, month: month, day: day, hour: 12)
    guard let date = Self.calendar(in: timeZone).date(from: parts) else {
      fatalError("A day has no noon")
    }
    return date
  }

  public func adding(days: Int) -> CalendarDay {
    CalendarDay(noon(in: .gmt).addingTimeInterval(Double(days) * Self.secondsADay), in: .gmt)
  }

  // How many days this is after `other`, or a negative number when it is before.
  public func days(after other: CalendarDay) -> Int {
    let seconds = noon(in: .gmt).timeIntervalSince(other.noon(in: .gmt))
    return Int((seconds / Self.secondsADay).rounded())
  }

  public static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
    (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
  }

  public var databaseValue: DatabaseValue {
    "\(Self.padded(year, to: 4))-\(Self.padded(month, to: 2))-\(Self.padded(day, to: 2))"
      .databaseValue
  }

  // Nil, which GRDB takes for an error, for anything but a real day.
  public static func fromDatabaseValue(_ value: DatabaseValue) -> CalendarDay? {
    guard let text = String.fromDatabaseValue(value),
      let match = text.wholeMatch(of: /(\d{4})-(\d{2})-(\d{2})/),
      let year = Int(match.1), let month = Int(match.2), let day = Int(match.3)
    else { return nil }
    let read = CalendarDay(year: year, month: month, day: day)
    // A day that isn't on the calendar, such as February 30, comes back as another.
    return CalendarDay(read.noon(in: .gmt), in: .gmt) == read ? read : nil
  }

  private static let secondsADay = 86_400.0

  // Whatever calendar the person's region uses, the parts are the Gregorian calendar's.
  private static func calendar(in timeZone: TimeZone) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar
  }

  private static func padded(_ number: Int, to length: Int) -> String {
    let digits = String(number)
    return String(repeating: "0", count: max(length - digits.count, 0)) + digits
  }
}

extension CalendarDay {
  // The day as a list reads it, with its year only when that isn't this one, such as "Jan 21".
  public func text(on today: CalendarDay) -> String {
    let format = Date.FormatStyle.dateTime.month(.abbreviated).day()
    return noon().formatted(year == today.year ? format : format.year())
  }

  // The day something happened, such as "yesterday", within a sentence.
  public func pastText(on today: CalendarDay) -> String {
    switch today.days(after: self) {
    case 0: "today"
    case 1: "yesterday"
    case 2...6: "\(today.days(after: self)) days ago"
    default: text(on: today)
    }
  }
}
