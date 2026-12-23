// Copyright Justin Bishop, 2026

import Foundation

// Food in the pantry or fridge, with each date some of it expires.
public struct CurrentItem: Identifiable, Hashable, Sendable {
  // One of its expiration dates, which is finished or removed on its own.
  public struct ExpirationDate: Identifiable, Hashable, Sendable {
    // The entry's row.
    public let id: Int64
    public let expiration: Expiration
  }

  public let id: UUID
  public let food: Food
  public let note: String
  public let isFlagged: Bool
  public let place: Place
  // The soonest first, and never empty.
  public let dates: [ExpirationDate]

  public var soonest: ExpirationDate {
    guard let first = dates.first else { fatalError("A current item has no entries") }
    return first
  }

  // When it expires, such as "Expires tomorrow, 2 more dates".
  public func expirationText(on today: CalendarDay) -> String {
    let text = soonest.expiration.text(on: today)
    switch dates.count - 1 {
    case 0: return text
    case 1: return "\(text), 1 more date"
    case let more: return "\(text), \(more) more dates"
    }
  }
}

// Food that was finished, one for each expiration date.
public struct FinishedItem: Identifiable, Hashable, Sendable {
  // The entry's row.
  public let id: Int64
  public let food: Food
  public let note: String
  public let isFlagged: Bool
  public let place: Place
  // Nil for food finished in version 1, which didn't keep the date.
  public let expiration: Expiration?
  public let finishedAt: Date

  public func finishedText(on today: CalendarDay) -> String {
    "Finished \(CalendarDay(finishedAt).pastText(on: today))"
  }
}

// What a form saves as an item: everything about it that a person can change.
public struct ItemDraft: Equatable, Sendable {
  public struct DraftDate: Identifiable, Equatable, Sendable {
    public let id: UUID
    // The entry it changes, or nil for a date the form added.
    let entry: Int64?
    public var day: CalendarDay?

    init(entry: Int64? = nil, day: CalendarDay?) {
      id = UUID()
      self.entry = entry
      self.day = day
    }
  }

  public enum Drawing: Equatable, Sendable {
    case chosen(key: String)
    // The app's own pick for the name, when the form has it already. A food that has a drawing
    // keeps that.
    case automatic(DrawingPick?)
  }

  public var name: String
  public var note: String
  public var isFlagged: Bool
  public var place: Place
  public var dates: [DraftDate]
  public var drawing: Drawing

  init(
    name: String = "",
    note: String = "",
    isFlagged: Bool = false,
    place: Place = .pantry,
    dates: [DraftDate] = [],
    drawing: Drawing = .automatic(nil)
  ) {
    self.name = name
    self.note = note
    self.isFlagged = isFlagged
    self.place = place
    self.dates = dates
    self.drawing = drawing
  }
}

// The app's pick of a drawing for a food's name.
public struct DrawingPick: Equatable, Sendable {
  // Nil when no drawing shows the food.
  let key: String?
  // The set it picked from. Another set may have a better drawing.
  let catalog: String
}
