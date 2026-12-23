// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// A finished item: when it was finished, when it expired, and adding it again.
struct FinishedItemDetailView: View {
  let model: FinishedItemsModel
  let item: FinishedItem
  let drawings: Drawings
  @State private var asksToDelete = false

  var body: some View {
    List {
      Section {
        FoodHeading(
          drawing: drawings.drawing(item.food.drawing),
          name: item.food.name,
          place: item.place,
          isFlagged: item.isFlagged
        )
      }
      if !item.note.isEmpty {
        Section {
          Text(item.note)
        } header: {
          SectionHeader("Note")
        }
      }
      Section {
        day("Finished", item.finishedAt)
        if let day = item.expiration?.day { self.day("Expiration Date", day.noon()) }
      }
      Section {
        Button("Add Again") {
          endEditing()
          model.addAgain(item)
        }
        Button(role: .destructive) {
          asksToDelete = true
        } label: {
          Text("Delete from Finished")
            .foregroundStyle(.danger)
        }
        .confirmationDialog(
          "Delete \(item.food.name)?",
          isPresented: $asksToDelete,
          titleVisibility: .visible
        ) {
          Button("Delete", role: .destructive) { model.delete(item) }
        } message: {
          Text("Pantry Dates forgets this time you finished it.")
        }
      }
    }
    .listStyle(.insetGrouped)
    .navigationTitle(item.food.name)
    .navigationBarTitleDisplayMode(.inline)
  }

  private func day(_ label: String, _ date: Date) -> some View {
    LabeledContent {
      Text(date, format: .dateTime.month(.abbreviated).day().year())
        .foregroundStyle(.muted)
    } label: {
      Text(label)
    }
  }
}
