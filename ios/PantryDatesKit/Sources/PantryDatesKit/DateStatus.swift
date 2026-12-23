// Copyright Justin Bishop, 2026

import Foundation

// Whether food with this date expires today or already has.
public func isExpired(_ date: Date, now: Date = Date()) -> Bool {
  isPastExpired(date, now: now) || Calendar.current.isDate(date, inSameDayAs: now)
}

// Whether food with this date expired before today.
public func isPastExpired(_ date: Date, now: Date = Date()) -> Bool {
  date < Calendar.current.startOfDay(for: now)
}

// Whether food with this date expires after today, but within a week.
public func isExpiringSoon(_ date: Date, now: Date = Date()) -> Bool {
  guard !isExpired(date, now: now) else { return false }
  let calendar = Calendar.current
  let today = calendar.startOfDay(for: now)
  guard
    let oneWeekFromNow = calendar.date(
      byAdding: .day,
      value: 7,
      to: today
    )
  else {
    return false
  }
  return date < oneWeekFromNow
}
