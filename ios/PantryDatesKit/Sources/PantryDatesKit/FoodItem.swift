// Copyright Justin Bishop, 2026

import Foundation
import GRDB

public struct FoodItem: Codable, Identifiable, Hashable, Sendable, FetchableRecord,
  MutablePersistableRecord
{
  public static let databaseTableName = "foodItem"

  static let expirationDates = hasMany(ExpirationDate.self)

  public var id: Int64?
  public var name: String
  public var notes: String
  public var flagged: Bool
  public var refrigerated: Bool
  public var symbolName: String

  public init(
    id: Int64? = nil,
    name: String = "",
    notes: String = "",
    flagged: Bool = false,
    refrigerated: Bool = false,
    symbolName: String = "utensils"
  ) {
    self.id = id
    self.name = name
    self.notes = notes
    self.flagged = flagged
    self.refrigerated = refrigerated
    self.symbolName = symbolName
  }

  // Update auto-incremented id upon successful insertion
  public mutating func didInsert(_ inserted: InsertionSuccess) {
    id = inserted.rowID
  }
}

public struct FoodItemInfo: Decodable, Identifiable, FetchableRecord, Hashable, Sendable {
  public var id: Int64? { foodItem.id }
  public var foodItem: FoodItem
  public var expirationDates: [ExpirationDate]

  public var sortedDates: [ExpirationDate] {
    expirationDates.sorted { $0.date < $1.date }
  }

  public var mostImminentDate: Date? {
    sortedDates.first?.date
  }
}
