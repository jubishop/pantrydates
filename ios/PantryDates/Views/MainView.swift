// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// The current and finished food, with a tab for each.
struct MainView: View {
  private enum List { case current, finished }

  @State private var list = List.current
  @State private var current: CurrentItemsModel
  @State private var finished: FinishedItemsModel
  private let services: Services

  init(services: Services) {
    self.services = services
    _current = State(initialValue: CurrentItemsModel(services: services))
    _finished = State(initialValue: FinishedItemsModel(services: services))
  }

  var body: some View {
    TabView(selection: $list) {
      Tab("Food", systemImage: "refrigerator", value: .current) {
        ListColumns(search: $current.search) {
          currentItems
        } details: {
          currentDetails
        }
      }
      Tab("Finished", systemImage: "checkmark.circle", value: .finished) {
        ListColumns(search: $finished.search) {
          finishedItems
        } details: {
          finishedDetails
        }
      }
    }
  }

  private var currentItems: some View { CurrentItemsView(model: current, services: services) }

  private var finishedItems: some View { FinishedItemsView(model: finished, services: services) }

  @ViewBuilder private var currentDetails: some View {
    if let item = current.selectedItem {
      ItemDetailView(model: current, item: item, drawings: services.drawings)
    } else {
      MessageView(
        title: "No Food Selected",
        systemImage: "refrigerator",
        text: "Pick a food to see its dates."
      )
    }
  }

  @ViewBuilder private var finishedDetails: some View {
    if let item = finished.selectedItem {
      FinishedItemDetailView(model: finished, item: item, drawings: services.drawings)
    } else {
      MessageView(
        title: "No Food Selected",
        systemImage: "checkmark.circle",
        text: "Pick a food to see when it was finished."
      )
    }
  }
}
