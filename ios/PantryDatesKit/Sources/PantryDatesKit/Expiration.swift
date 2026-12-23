// Copyright Justin Bishop, 2026

// When food expires, and how close that is.
public struct Expiration: Hashable, Sendable {
  public enum Urgency: CaseIterable, Sendable {
    // Before today.
    case expired
    case today
    // After today, but within a week.
    case soon
    case later
    // Only food from an old version that lost its dates has none.
    case undated
  }

  public let day: CalendarDay?

  public init(_ day: CalendarDay?) {
    self.day = day
  }

  public func urgency(on today: CalendarDay) -> Urgency {
    guard let day else { return .undated }
    switch day.days(after: today) {
    case ..<0: return .expired
    case 0: return .today
    case 1...6: return .soon
    default: return .later
    }
  }

  // Says the urgency in words, such as "Expires tomorrow".
  public func text(on today: CalendarDay) -> String {
    guard let day else { return "No expiration date" }
    switch day.days(after: today) {
    case ..<0: return "Expired \(day.pastText(on: today))"
    case 0: return "Expires today"
    case 1: return "Expires tomorrow"
    case 2...6: return "Expires in \(day.days(after: today)) days"
    default: return "Expires \(day.text(on: today))"
    }
  }
}
