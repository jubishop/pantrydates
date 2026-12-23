// Copyright Justin Bishop, 2026

import Foundation
import GRDB

public struct ExpirationDate: Codable, Identifiable, Hashable, Sendable,
  FetchableRecord, MutablePersistableRecord
{
  public static let databaseTableName = "expirationDate"

  static let foodItem = belongsTo(FoodItem.self)

  public var id: Int64?
  public var foodItemId: Int64
  public var date: Date

  public init(
    id: Int64? = nil,
    foodItemId: Int64,
    date: Date = Date()
  ) {
    self.id = id
    self.foodItemId = foodItemId
    self.date = date
  }

  public mutating func didInsert(_ inserted: InsertionSuccess) {
    id = inserted.rowID
  }
}
