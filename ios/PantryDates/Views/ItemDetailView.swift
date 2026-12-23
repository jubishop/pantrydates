// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// An item in the pantry or fridge: its drawing, place, and note, and each of its dates, which are
// finished or removed one at a time.
struct ItemDetailView: View {
  let model: CurrentItemsModel
  let item: CurrentItem
  let drawings: Drawings
  @State private var asksToDelete = false
  @Environment(\.today) private var today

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
        ForEach(item.dates) { date in dateRow(date) }
      } header: {
        SectionHeader(item.dates.count == 1 ? "Expiration Date" : "Expiration Dates")
      }
      Section {
        Button(role: .destructive) {
          asksToDelete = true
        } label: {
          // The title alone, since an icon beside it can clip it at the largest text sizes.
          Text("Delete Food")
            .foregroundStyle(.danger)
        }
        .confirmationDialog(
          "Delete \(item.food.name)?",
          isPresented: $asksToDelete,
          titleVisibility: .visible
        ) {
          Button("Delete", role: .destructive) { model.delete(item) }
        } message: {
          Text("It won't move to Finished.")
        }
      }
    }
    .listStyle(.insetGrouped)
    .navigationTitle(item.food.name)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Button(
          item.isFlagged ? "Unflag" : "Flag",
          systemImage: item.isFlagged ? "flag.fill" : "flag"
        ) { model.toggleFlag(item) }
      }
      ToolbarItem(placement: .topBarTrailing) {
        Button("Edit", systemImage: "pencil") {
          endEditing()
          model.edit(item)
        }
      }
    }
  }

  private func dateRow(_ date: CurrentItem.ExpirationDate) -> some View {
    let text = date.expiration.text(on: today)
    return HStack(spacing: 12) {
      VStack(alignment: .leading, spacing: 2) {
        ExpirationLabel(text: text, urgency: date.expiration.urgency(on: today))
        if let day = date.expiration.day {
          Text(day.noon(), format: .dateTime.weekday(.wide).month(.wide).day().year())
            .font(.subheadline)
            .foregroundStyle(.muted)
        }
      }
      .accessibilityElement(children: .combine)
      Spacer(minLength: 0)
      Button("Finish", systemImage: "checkmark.circle") { model.finish(item, date) }
        .labelStyle(.iconOnly)
        .imageScale(.large)
        .frame(minWidth: 44, minHeight: 44)
        .buttonStyle(.borderless)
        .accessibilityLabel("Finish")
        .accessibilityValue(text)
    }
    .swipeActions(edge: .trailing) {
      Button("Finish", systemImage: "checkmark.circle") { model.finish(item, date) }
        .tint(.green)
      if item.dates.count > 1 {
        Button("Remove", systemImage: "trash", role: .destructive) { model.remove(date) }
      }
    }
  }
}
