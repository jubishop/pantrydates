// Copyright Justin Bishop, 2026

import Foundation
import GRDB

public struct FinishedItem: Codable, Identifiable, Hashable, Sendable,
  FetchableRecord, MutablePersistableRecord
{
  public static let databaseTableName = "finishedItem"

  public var id: Int64?
  public var name: String
  public var notes: String
  public var finishedDate: Date
  public var flagged: Bool
  public var refrigerated: Bool
  public var symbolName: String

  public init(
    id: Int64? = nil,
    name: String = "",
    notes: String = "",
    finishedDate: Date = Date(),
    flagged: Bool = false,
    refrigerated: Bool = false,
    symbolName: String = "utensils"
  ) {
    self.id = id
    self.name = name
    self.notes = notes
    self.finishedDate = finishedDate
    self.flagged = flagged
    self.refrigerated = refrigerated
    self.symbolName = symbolName
  }

  public mutating func didInsert(_ inserted: InsertionSuccess) {
    id = inserted.rowID
  }
}
