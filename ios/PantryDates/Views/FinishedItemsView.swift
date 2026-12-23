// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// The food already finished, the last finished first, beside the details of the item picked. An
// iPhone shows one at a time.
struct FinishedItemsView: View {
  @State private var model: FinishedItemsModel
  @State private var columns = NavigationSplitViewVisibility.all
  @Environment(\.today) private var today
  private let services: Services

  init(services: Services) {
    self.services = services
    _model = State(initialValue: FinishedItemsModel(services: services))
  }

  var body: some View {
    NavigationSplitView(columnVisibility: $columns) {
      content
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemGroupedBackground), ignoresSafeAreaEdges: .all)
        .navigationTitle("Finished")
        .searchable(
          text: $model.search,
          placement: .navigationBarDrawer(displayMode: .always),
          prompt: "Search"
        )
        .toolbar(removing: .sidebarToggle)
        .navigationSplitViewColumnWidth(min: 320, ideal: 400, max: 480)
    } detail: {
      if let item = model.selectedItem {
        FinishedItemDetailView(model: model, item: item, drawings: services.drawings)
      } else {
        MessageView(
          title: "No Food Selected",
          systemImage: "checkmark.circle",
          text: "Pick a food to see when it was finished."
        )
      }
    }
    .navigationSplitViewStyle(.balanced)
    .onAppear { model.start() }
    .sheet(item: $model.form) { ItemFormView(model: $0) }
    .problemAlert($model.problem)
  }

  @ViewBuilder private var content: some View {
    switch model.contents {
    case .loading:
      Color.clear
    case .items(let items):
      List(items, selection: $model.selection) { row($0) }
        .listStyle(.insetGrouped)
    case .noFood:
      MessageView(
        title: "Nothing Finished Yet",
        systemImage: "checkmark.circle",
        text: "Food you finish moves here, ready to add again."
      )
    case .noMatches:
      MessageView(
        title: "No Results",
        systemImage: "magnifyingglass",
        text: "No finished food has a name with that in it."
      )
    }
  }

  private func row(_ item: FinishedItem) -> some View {
    let status = item.finishedText(on: today)
    return NavigationLink(value: item.id) {
      FoodRow(
        drawing: services.drawings.drawing(item.food.drawing),
        name: item.food.name,
        note: item.note,
        isFlagged: item.isFlagged,
        statusText: status
      ) {
        Text(status)
          .foregroundStyle(.muted)
      }
    }
    .foodRowBackground(isSelected: model.selection == item.id)
    .swipeActions(edge: .leading) { addAgainButton(item).tint(.blue) }
    .swipeActions(edge: .trailing) { deleteButton(item) }
    .contextMenu {
      addAgainButton(item)
      deleteButton(item)
    }
  }

  private func addAgainButton(_ item: FinishedItem) -> some View {
    Button("Add Again", systemImage: "plus.circle") {
      endEditing()
      model.addAgain(item)
    }
  }

  private func deleteButton(_ item: FinishedItem) -> some View {
    Button("Delete", systemImage: "trash", role: .destructive) { model.delete(item) }
  }
}
