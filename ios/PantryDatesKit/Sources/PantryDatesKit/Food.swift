// Copyright Justin Bishop, 2026

import Foundation
import GRDB

// A food by name, which every entry of it shares. Names that differ only in case or the spaces
// around them are the same food.
public struct Food: Identifiable, Hashable, Sendable {
  public let id: Int64
  public let name: String
  // Its drawing's key in the clip art set, or nil when none was a match or none was looked for yet.
  public let drawing: String?
  // Whether a person chose the drawing, rather than the app from the name.
  public let choseDrawing: Bool
}

// Where food is kept.
public enum Place: String, CaseIterable, Codable, Sendable, DatabaseValueConvertible {
  case pantry
  case fridge

  public var name: String {
    switch self {
    case .pantry: "Pantry"
    case .fridge: "Fridge"
    }
  }
}

// A food added before, which the form for a new item suggests.
public struct KnownFood: Identifiable, Hashable, Sendable {
  public let food: Food
  // Where it was last added.
  public let place: Place
  // Whether it is current or finished. Any other was deleted, and stays only to be suggested.
  public let isListed: Bool

  public var id: Int64 { food.id }
}

enum FoodName {
  static func trimmed(_ name: String) -> String {
    name.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  // What the database matches foods by. Changing it takes a migration, since foods hold it.
  static func matching(_ name: String) -> String {
    trimmed(name).precomposedStringWithCanonicalMapping
      .folding(options: .caseInsensitive, locale: nil)
  }
}
