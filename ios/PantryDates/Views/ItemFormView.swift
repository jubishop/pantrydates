// Copyright Justin Bishop, 2026

import ClipArt
import PantryDatesKit
import SwiftUI

// The form that adds an item or edits one, as a sheet. As the person types a new item's name, the
// foods added before that have it in their names show as rows right under it. Swiping one that was
// deleted forgets it.
struct ItemFormView: View {
  @Bindable var model: ItemFormModel
  @Environment(\.dismiss) private var dismiss
  @Environment(\.today) private var today
  @FocusState private var isNaming: Bool
  @State private var hasAppeared = false

  var body: some View {
    NavigationStack {
      Form {
        nameSection
        Section {
          Picker("Place", selection: $model.draft.place) {
            ForEach(Place.allCases, id: \.self) { Text($0.name) }
          }
          .pickerStyle(.segmented)
          Toggle("Flagged", isOn: $model.draft.isFlagged)
          TextField("Note", text: $model.draft.note, axis: .vertical)
            // Once it has text, VoiceOver would read only that.
            .accessibilityLabel("Note")
        }
        datesSection
      }
      .navigationTitle(model.purpose == .add ? "New Food" : "Edit Food")
      .navigationBarTitleDisplayMode(.inline)
      .navigationDestination(item: $model.chooser) { DrawingChooserView(model: $0) }
      .toolbar { toolbar }
    }
    .interactiveDismissDisabled(model.hasChanges)
    .problemAlert($model.problem)
    .task(id: model.draft.name) { await model.pickDrawing() }
    .onChange(of: model.isSaved) { dismiss() }
    .onAppear {
      // Only as the form opens: bringing the keyboard back as the drawings' screen closes can hang
      // the app.
      guard !hasAppeared else { return }
      hasAppeared = true
      isNaming = model.draft.name.isEmpty
    }
  }

  private var nameSection: some View {
    Section {
      HStack(spacing: 12) {
        Button {
          endEditing()
          model.chooseDrawing()
        } label: {
          DrawingView(drawing: model.drawing, side: 56)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Change Drawing")
        .accessibilityValue(model.drawing.name)
        TextField("Name", text: $model.draft.name)
          .font(.title3)
          .textInputAutocapitalization(.words)
          .submitLabel(.done)
          .focused($isNaming)
      }
      ForEach(model.suggestions) { suggestion in
        Button {
          model.take(suggestion)
          endEditing()
        } label: {
          HStack(spacing: 12) {
            DrawingView(drawing: model.drawing(of: suggestion), side: 32)
            Text(suggestion.food.name)
              .foregroundStyle(Color.primary)
            Spacer(minLength: 0)
            Text(suggestion.place.name)
              .font(.subheadline)
              .foregroundStyle(.muted)
          }
        }
        .accessibilityLabel("Use \(suggestion.food.name)")
        .accessibilityValue(suggestion.place.name)
        .swipeActions(edge: .trailing) {
          // Food in either list is always suggested.
          if !suggestion.isListed {
            Button("Forget", systemImage: "trash", role: .destructive) { model.forget(suggestion) }
          }
        }
      }
    }
  }

  private var datesSection: some View {
    Section {
      ForEach($model.draft.dates) { $date in
        dateRow($date)
          .swipeActions(edge: .trailing) {
            if model.canRemoveDates {
              Button("Remove", systemImage: "trash", role: .destructive) { model.removeDate(date) }
            }
          }
      }
      Button("Add Date", systemImage: "plus") {
        endEditing()
        model.addDate()
      }
    } header: {
      SectionHeader(model.draft.dates.count == 1 ? "Expiration Date" : "Expiration Dates")
    }
  }

  @ViewBuilder private func dateRow(_ date: Binding<ItemDraft.DraftDate>) -> some View {
    let expiration = Expiration(date.wrappedValue.day)
    let label = ExpirationLabel(
      text: expiration.text(on: today),
      urgency: expiration.urgency(on: today)
    )
    if let day = date.wrappedValue.day {
      DatePicker(
        selection: Binding(
          get: { day.noon() },
          set: { date.wrappedValue.day = CalendarDay($0) }
        ),
        displayedComponents: .date
      ) { label }
    } else {
      LabeledContent {
        Button("Set Date") { date.wrappedValue.day = today }
      } label: {
        label
      }
    }
  }

  @ToolbarContentBuilder private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .cancellationAction) {
      Button("Cancel", systemImage: "xmark", role: .cancel) {
        endEditing()
        dismiss()
      }
    }
    ToolbarItem(placement: .confirmationAction) {
      Button("Save", systemImage: "checkmark", role: .confirm) {
        endEditing()
        model.save()
      }
      .disabled(!model.canSave)
    }
  }
}
