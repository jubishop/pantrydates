// Copyright Justin Bishop, 2026

import Foundation
import GRDB
import Observation

// The food already finished: what the list shows, which item is open, and what a person can do to
// one.
@MainActor
@Observable
public final class FinishedItemsModel {
  // What the list shows.
  public enum Contents: Equatable, Sendable {
    case loading
    case items([FinishedItem])
    case noFood
    // No item's name has the search's text.
    case noMatches
  }

  public var search = ""
  // The item whose details show.
  public var selection: Int64?
  // The form that adds an item again, while it shows.
  public var form: ItemFormModel?
  // What went wrong with the last change, for an alert.
  public var problem: String?
  private var items: [FinishedItem]?
  @ObservationIgnored private var observation: AnyDatabaseCancellable?
  private let services: Services

  public init(services: Services) {
    self.services = services
  }

  // Follows the database from now on.
  public func start() {
    guard observation == nil else { return }
    observation = services.database.observe(
      AppDatabase.finishedItems,
      onError: { [weak self] error in self?.fail(.observeFinishedItems, error) },
      onChange: { [weak self] items in self?.show(items) }
    )
  }

  public var contents: Contents {
    guard let items else { return .loading }
    if items.isEmpty { return .noFood }
    let search = FoodName.trimmed(search)
    guard !search.isEmpty else { return .items(items) }
    let found = items.filter { $0.food.name.localizedStandardContains(search) }
    return found.isEmpty ? .noMatches : .items(found)
  }

  public var selectedItem: FinishedItem? { items?.first { $0.id == selection } }

  // Opens a form for a new item like the finished one, with a date of its own.
  public func addAgain(_ item: FinishedItem) {
    form = ItemFormModel(
      adding: ItemDraft(
        name: item.food.name,
        note: item.note,
        isFlagged: item.isFlagged,
        place: item.place
      ),
      services: services
    )
  }

  public func delete(_ item: FinishedItem) {
    do {
      try services.database.delete(entry: item.id)
    } catch {
      fail(.deleteFinishedItem, error)
    }
  }

  private func show(_ items: [FinishedItem]) {
    self.items = items
    if let selection, !items.contains(where: { $0.id == selection }) { self.selection = nil }
  }

  private func fail(_ action: AppFailure, _ error: any Error) {
    services.reporter.report(action, error)
    problem = action.explanation
  }
}
