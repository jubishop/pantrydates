// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// The food already finished, the last finished first.
struct FinishedItemsView: View {
  @Bindable var model: FinishedItemsModel
  let services: Services
  @Environment(\.today) private var today

  var body: some View {
    content
      .scrollContentBackground(.hidden)
      .background(Color(uiColor: .systemGroupedBackground), ignoresSafeAreaEdges: .all)
      .navigationTitle("Finished")
      .onAppear { model.start() }
      .sheet(item: $model.form) { ItemFormView(model: $0) }
      .problemAlert($model.problem)
  }

  @ViewBuilder private var content: some View {
    switch model.contents {
    case .loading:
      Color.clear
    case .items(let items):
      List(items, selection: $model.selection.endingEditing()) { row($0) }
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
    .keyboardSafeContextMenu {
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
