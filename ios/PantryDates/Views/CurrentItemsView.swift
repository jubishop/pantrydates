// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

struct CurrentItemsView: View {
  // The copy of the database that the share sheet offers.
  private struct ExportedFile: Identifiable {
    let id = UUID()
    let url: URL
  }

  @Environment(\.failureReporter) private var failureReporter
  @Environment(\.feedbackSender) private var feedbackSender

  let database: AppDatabase

  @State private var itemInfos: [FoodItemInfo] = []
  @State private var showingAddSheet = false
  @State private var showFlaggedOnly = false
  @State private var filterText = ""
  @State private var exportedFile: ExportedFile?
  // The feedback form's model while its sheet shows.
  @State private var feedback: FeedbackModel?

  private var pantryInfos: [FoodItemInfo] {
    filteredInfos(refrigerated: false)
  }

  private var fridgeInfos: [FoodItemInfo] {
    filteredInfos(refrigerated: true)
  }

  private func filteredInfos(
    refrigerated: Bool
  ) -> [FoodItemInfo] {
    var result =
      showFlaggedOnly ? itemInfos.filter { $0.foodItem.flagged } : itemInfos
    if !filterText.isEmpty {
      result = result.filter {
        $0.foodItem.name.localizedCaseInsensitiveContains(filterText)
      }
    }
    return result.filter {
      $0.foodItem.refrigerated == refrigerated
    }
  }

  var body: some View {
    NavigationStack {
      List {
        Section("Pantry") {
          ForEach(pantryInfos) { info in
            itemRow(info)
          }
        }
        Section("Fridge") {
          ForEach(fridgeInfos) { info in
            itemRow(info)
          }
        }
      }
      .safeAreaInset(edge: .top) {
        FilterField(text: $filterText)
      }
      .task {
        do {
          for try await updatedInfos
            in database.observeAllItemInfos()
          {
            itemInfos = updatedInfos
          }
        } catch {
          failureReporter.report(.observeItems, error)
        }
      }
      .navigationTitle("Food")
      .navigationDestination(for: FoodItemInfo.self) { info in
        ItemDetailView(database: database, info: info)
      }
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button {
            showFlaggedOnly.toggle()
          } label: {
            Image(
              systemName: showFlaggedOnly
                ? "flag.fill" : "flag"
            )
          }
          .tint(showFlaggedOnly ? .orange : nil)
        }
        ToolbarItem(placement: .primaryAction) {
          Button {
            showingAddSheet = true
          } label: {
            Image(systemName: "plus")
          }
        }
        ToolbarItem(placement: .topBarLeading) {
          Button {
            exportDatabase()
          } label: {
            Image(systemName: "square.and.arrow.up")
          }
        }
        ToolbarItem(placement: .topBarLeading) {
          Button("Send Feedback", systemImage: "exclamationmark.bubble") {
            endEditing()
            feedback = FeedbackModel(sender: feedbackSender)
          }
        }
      }
      .sheet(isPresented: $showingAddSheet) {
        AddItemView(database: database)
      }
      .sheet(item: $exportedFile) { file in
        ActivityView(activityItems: [file.url])
      }
      .sheet(item: $feedback) { FeedbackView(model: $0) }
    }
  }

  private func itemRow(_ info: FoodItemInfo) -> some View {
    guard let date = info.mostImminentDate else {
      fatalError("Item has no expiration dates")
    }
    return NavigationLink(value: info) {
      FoodItemRow(
        symbolName: info.foodItem.symbolName,
        flagged: info.foodItem.flagged,
        name: info.foodItem.name,
        notes: info.foodItem.notes,
        date: date,
        dateColor: dateColor(for: date),
        dateBold: isPastExpired(date)
      )
    }
    .swipeActions(edge: .leading) {
      Button {
        toggleFlagged(info: info)
      } label: {
        Image(
          systemName: info.foodItem.flagged
            ? "flag.slash" : "flag"
        )
      }
      .tint(.orange)
    }
    .swipeActions(edge: .trailing) {
      Button {
        finishItemDate(info)
      } label: {
        Image(systemName: "checkmark.circle")
      }
      .tint(.green)
      Button(role: .destructive) {
        deleteItem(info.foodItem)
      } label: {
        Image(systemName: "trash")
      }
    }
  }

  private func finishItemDate(_ info: FoodItemInfo) {
    do {
      try database.finishItemDate(info)
    } catch {
      failureReporter.report(.finishItem, error)
    }
  }

  private func deleteItem(_ item: FoodItem) {
    do {
      try database.deleteItem(item)
    } catch {
      failureReporter.report(.deleteItem, error)
    }
  }

  private func exportDatabase() {
    do {
      exportedFile = ExportedFile(url: try database.export(to: .temporaryDirectory))
    } catch {
      failureReporter.report(.export, error)
    }
  }

  private func toggleFlagged(info: FoodItemInfo) {
    guard let id = info.id else { return }
    do {
      try database.toggleFlagged(id: id)
    } catch {
      failureReporter.report(.flagItem, error)
    }
  }
}
