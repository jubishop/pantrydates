// Copyright Justin Bishop, 2026

import Foundation
import GRDB
import Observation

// The food in the pantry and fridge: what the list shows, which item is open, and what a person can
// do to one.
@MainActor
@Observable
public final class CurrentItemsModel {
  public struct Section: Identifiable, Equatable, Sendable {
    public let place: Place
    public let items: [CurrentItem]

    public var id: Place { place }
  }

  // What the list shows.
  public enum Contents: Equatable, Sendable {
    case loading
    case sections([Section])
    // Nothing is in the pantry or fridge.
    case noFood
    case noFlaggedFood
    // No item's name has the search's text.
    case noMatches
  }

  public var search = ""
  public var showsFlaggedOnly = false
  // The item whose details show.
  public var selection: UUID?
  // The form that adds or edits an item, while it shows.
  public var form: ItemFormModel?
  // What went wrong with the last change, for an alert.
  public var problem: String?
  private var items: [CurrentItem]?
  @ObservationIgnored private var observation: AnyDatabaseCancellable?
  private let services: Services

  public init(services: Services) {
    self.services = services
  }

  // Follows the database from now on.
  public func start() {
    guard observation == nil else { return }
    observation = services.database.observe(
      AppDatabase.currentItems,
      onError: { [weak self] error in self?.fail(.observeItems, error) },
      onChange: { [weak self] items in self?.show(items) }
    )
  }

  public var contents: Contents {
    guard let items else { return .loading }
    if items.isEmpty { return .noFood }
    var shown = items
    if showsFlaggedOnly { shown = shown.filter(\.isFlagged) }
    if shown.isEmpty { return .noFlaggedFood }
    let search = FoodName.trimmed(search)
    if !search.isEmpty {
      shown = shown.filter { $0.food.name.localizedStandardContains(search) }
    }
    if shown.isEmpty { return .noMatches }
    return .sections(
      Place.allCases.compactMap { place in
        let items = shown.filter { $0.place == place }
        return items.isEmpty ? nil : Section(place: place, items: items)
      }
    )
  }

  public var selectedItem: CurrentItem? { items?.first { $0.id == selection } }

  public func add() {
    form = ItemFormModel(adding: ItemDraft(), services: services)
  }

  public func edit(_ item: CurrentItem) {
    form = ItemFormModel(editing: item, services: services)
  }

  public func toggleFlag(_ item: CurrentItem) {
    perform(.flagItem) { try services.database.setFlagged(!item.isFlagged, item: item.id) }
  }

  // Finishes one of an item's dates, the soonest unless given another. The item stays for the rest.
  public func finish(_ item: CurrentItem, _ date: CurrentItem.ExpirationDate? = nil) {
    perform(.finishItem) { try services.database.finish(entry: (date ?? item.soonest).id) }
  }

  // Removes one of an item's dates without finishing it.
  public func remove(_ date: CurrentItem.ExpirationDate) {
    perform(.deleteDate) { try services.database.delete(entry: date.id) }
  }

  public func delete(_ item: CurrentItem) {
    perform(.deleteItem) { try services.database.delete(item: item.id) }
  }

  private func show(_ items: [CurrentItem]) {
    self.items = items
    // An item that was finished or deleted closes its details.
    if let selection, !items.contains(where: { $0.id == selection }) { self.selection = nil }
  }

  private func perform(_ action: AppFailure, _ change: () throws -> Void) {
    do {
      try change()
    } catch {
      fail(action, error)
    }
  }

  private func fail(_ action: AppFailure, _ error: any Error) {
    services.reporter.report(action, error)
    problem = action.explanation
  }
}

extension AppFailure {
  // What an alert says, which leaves out the error's own words, written for developers.
  var explanation: String {
    switch self {
    case .observeItems, .observeFinishedItems, .loadFoods:
      "Pantry Dates couldn't read your food. Close the app and open it again."
    case .export:
      "Pantry Dates couldn't make a copy of your food. Check that there is free space."
    default:
      "Pantry Dates couldn't save that change. Check that there is free space, then try again."
    }
  }
}
