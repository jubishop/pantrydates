// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// The food in the pantry and fridge, soonest to expire first, beside the details of the item picked.
// An iPhone shows one at a time.
struct CurrentItemsView: View {
  @State private var model: CurrentItemsModel
  @State private var columns = NavigationSplitViewVisibility.all
  // The item whose deletion the person is asked about.
  @State private var deleting: CurrentItem?
  // The feedback form's model while its sheet shows.
  @State private var feedback: FeedbackModel?
  @Environment(\.today) private var today
  @Environment(\.feedbackSender) private var feedbackSender
  private let services: Services

  init(services: Services) {
    self.services = services
    _model = State(initialValue: CurrentItemsModel(services: services))
  }

  var body: some View {
    NavigationSplitView(columnVisibility: $columns) {
      content
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemGroupedBackground), ignoresSafeAreaEdges: .all)
        .navigationTitle("Food")
        .searchable(
          text: $model.search,
          placement: .navigationBarDrawer(displayMode: .always),
          prompt: "Search"
        )
        .toolbar { toolbar }
        .toolbar(removing: .sidebarToggle)
        .navigationSplitViewColumnWidth(min: 320, ideal: 400, max: 480)
    } detail: {
      if let item = model.selectedItem {
        ItemDetailView(model: model, item: item, drawings: services.drawings)
      } else {
        MessageView(
          title: "No Food Selected",
          systemImage: "refrigerator",
          text: "Pick a food to see its dates."
        )
      }
    }
    .navigationSplitViewStyle(.balanced)
    .onAppear { model.start() }
    .sheet(item: $model.form) { ItemFormView(model: $0) }
    .sheet(item: $feedback) { FeedbackView(model: $0) }
    .problemAlert($model.problem)
  }

  @ViewBuilder private var content: some View {
    switch model.contents {
    case .loading:
      Color.clear
    case .sections(let sections):
      List(selection: $model.selection) {
        ForEach(sections) { section in
          Section {
            ForEach(section.items) { row($0) }
          } header: {
            SectionHeader(section.place.name)
          }
        }
      }
      .listStyle(.insetGrouped)
    case .noFood:
      MessageView(
        title: "No Food Yet",
        systemImage: "refrigerator",
        text: "Add what's in your pantry and fridge to see what expires first."
      ) {
        Button("Add Food", systemImage: "plus", action: add)
          .buttonStyle(.bordered)
          .controlSize(.large)
      }
    case .noFlaggedFood:
      MessageView(
        title: "No Flagged Food",
        systemImage: "flag",
        text: "Swipe right on a food to flag it."
      )
    case .noMatches:
      MessageView(
        title: "No Results",
        systemImage: "magnifyingglass",
        text: model.showsFlaggedOnly
          ? "No flagged food has a name with that in it." : "No food has a name with that in it."
      )
    }
  }

  private func row(_ item: CurrentItem) -> some View {
    let status = item.expirationText(on: today)
    return NavigationLink(value: item.id) {
      FoodRow(
        drawing: services.drawings.drawing(item.food.drawing),
        name: item.food.name,
        note: item.note,
        isFlagged: item.isFlagged,
        statusText: status
      ) {
        ExpirationLabel(text: status, urgency: item.soonest.expiration.urgency(on: today))
      }
    }
    .foodRowBackground(isSelected: model.selection == item.id)
    .swipeActions(edge: .leading) { flagButton(item).tint(.orange) }
    .swipeActions(edge: .trailing) {
      finishButton(item).tint(.green)
      // The list takes a row away as soon as someone taps a destructive swipe button, and the question
      // the row asks goes with it.
      deleteButton(item, role: item.dates.count > 1 ? nil : .destructive).tint(.red)
    }
    .contextMenu {
      finishButton(item)
      flagButton(item)
      Button("Edit", systemImage: "pencil") { model.edit(item) }
      deleteButton(item, role: .destructive)
    }
    // It asks from the row it is about.
    .confirmationDialog(
      "Delete \(item.food.name)?",
      isPresented: Binding(
        get: { deleting?.id == item.id },
        set: { shown in if !shown { deleting = nil } }
      ),
      titleVisibility: .visible
    ) {
      Button("Delete", role: .destructive) { model.delete(item) }
    } message: {
      Text("All \(item.dates.count) of its dates go too, and none move to Finished.")
    }
  }

  private func finishButton(_ item: CurrentItem) -> some View {
    Button("Finish", systemImage: "checkmark.circle") { model.finish(item) }
  }

  private func flagButton(_ item: CurrentItem) -> some View {
    Button(
      item.isFlagged ? "Unflag" : "Flag",
      systemImage: item.isFlagged ? "flag.slash" : "flag"
    ) { model.toggleFlag(item) }
  }

  // Deletes an item with one date at once, and asks before deleting several.
  private func deleteButton(_ item: CurrentItem, role: ButtonRole?) -> some View {
    Button("Delete", systemImage: "trash", role: role) {
      if item.dates.count > 1 { deleting = item } else { model.delete(item) }
    }
  }

  @ToolbarContentBuilder private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .topBarLeading) {
      Menu("More", systemImage: "ellipsis") {
        ShareLink(
          item: DatabaseExport(services: services),
          preview: SharePreview("Pantry Dates Database")
        ) {
          Label("Export Database", systemImage: "square.and.arrow.up")
        }
        Button("Send Feedback", systemImage: "exclamationmark.bubble") {
          endEditing()
          feedback = FeedbackModel(sender: feedbackSender)
        }
      }
    }
    ToolbarItem(placement: .topBarTrailing) {
      Toggle(
        "Flagged Only",
        systemImage: model.showsFlaggedOnly ? "flag.fill" : "flag",
        isOn: $model.showsFlaggedOnly
      )
    }
    ToolbarItem(placement: .topBarTrailing) {
      Button("Add Food", systemImage: "plus", action: add)
    }
  }

  private func add() {
    endEditing()
    model.add()
  }
}
