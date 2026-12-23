// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// The current and finished food. An iPhone has a tab for each, and an iPad a picker over the list.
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
    // In iOS 27, a split view in a tab leaves an empty strip under an iPad's tab bar the first time
    // the tab opens, so an iPad has one split view and no tabs.
    if UIDevice.current.userInterfaceIdiom == .pad { columns } else { tabs }
  }

  private var columns: some View {
    ListColumns(search: list == .current ? $current.search : $finished.search) {
      // In a Group, each switch would make a new picker, whose selection jumps rather than slides.
      ZStack {
        switch list {
        case .current: currentItems
        case .finished: finishedItems
        }
      }
      .safeAreaBar(edge: .top) {
        Picker("List", selection: $list) {
          Text("Food").tag(List.current)
          Text("Finished").tag(List.finished)
        }
        .pickerStyle(.segmented)
        // A segmented picker keeps its own label from VoiceOver.
        .accessibilityElement(children: .contain)
        .accessibilityLabel("List")
        .padding(.horizontal)
        .padding(.bottom, 8)
      }
    } details: {
      switch list {
      case .current: currentDetails
      case .finished: finishedDetails
      }
    }
  }

  private var tabs: some View {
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
