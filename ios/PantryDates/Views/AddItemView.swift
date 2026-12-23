// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

struct AddItemView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.failureReporter) private var failureReporter
  @Environment(\.iconSuggester) private var iconSuggester

  let database: AppDatabase
  let initialItem: FoodItem?

  @State private var item: FoodItem
  @State private var expirationDates: [Date] = [Date()]
  @State private var newDate = Date()
  @State private var userDidSelectSymbol: Bool
  @State private var isGeneratingSymbol = false
  @State private var lastGeneratedName = ""
  @State private var finishedNames: [String] = []
  @FocusState private var isNameFocused: Bool

  init(database: AppDatabase, initialItem: FoodItem? = nil) {
    self.database = database
    self.initialItem = initialItem
    if let initial = initialItem {
      _item = State(
        initialValue: FoodItem(
          name: initial.name,
          notes: initial.notes,
          flagged: initial.flagged,
          refrigerated: initial.refrigerated,
          symbolName: initial.symbolName
        )
      )
      _userDidSelectSymbol = State(initialValue: true)
    } else {
      _item = State(initialValue: FoodItem())
      _userDidSelectSymbol = State(initialValue: false)
    }
  }

  var body: some View {
    NavigationStack {
      Form {
        SymbolPicker(
          symbolName: $item.symbolName,
          userDidSelectSymbol: $userDidSelectSymbol,
          itemName: item.name,
          flagged: item.flagged,
          isGeneratingSymbol: isGeneratingSymbol,
          onSuggestSymbol: suggestSymbol
        )
        ItemFormFields(item: $item) {
          TextField("Item Name", text: $item.name)
            .focused($isNameFocused)
            .onAppear {
              if item.name.isEmpty {
                isNameFocused = true
              }
            }
            .onChange(of: isNameFocused) { _, focused in
              if !focused { handleNameFocusLost() }
            }
            .toolbar {
              ToolbarItemGroup(placement: .keyboard) {
                if !filteredSuggestions.isEmpty {
                  ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                      ForEach(filteredSuggestions, id: \.self) { name in
                        Button(name) {
                          item.name = name
                          isNameFocused = false
                        }
                        .font(.callout)
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                      }
                    }
                  }
                }
              }
            }
        }
        Section("Expiration Dates") {
          ForEach(Array(expirationDates.enumerated()), id: \.offset) { index, _ in
            DatePicker(
              expirationDates[index]
                .formatted(
                  date: .abbreviated,
                  time: .omitted
                ),
              selection: $expirationDates[index],
              displayedComponents: .date
            )
            .swipeActions(edge: .trailing) {
              if expirationDates.count > 1 {
                Button(role: .destructive) {
                  expirationDates.remove(at: index)
                } label: {
                  Image(systemName: "trash")
                }
              }
            }
          }
          HStack {
            DatePicker(
              "New Date",
              selection: $newDate,
              displayedComponents: .date
            )
            Button {
              expirationDates.append(newDate)
            } label: {
              Image(systemName: "plus.circle.fill")
                .foregroundStyle(.green)
            }
            .buttonStyle(.borderless)
          }
        }
      }
      .onAppear { loadFinishedNames() }
      .navigationTitle("New Item")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") {
            dismiss()
          }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") {
            saveItem()
            dismiss()
          }
          .disabled(item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }
    }
  }

  private var filteredSuggestions: [String] {
    let query = item.name.lowercased()
    return finishedNames.filter { $0.lowercased().contains(query) }
  }

  private func loadFinishedNames() {
    do {
      finishedNames = try database.fetchDistinctFinishedNames()
    } catch {
      failureReporter.report(.loadNames, error)
    }
  }

  private func handleNameFocusLost() {
    let trimmedName = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !userDidSelectSymbol,
      !trimmedName.isEmpty,
      trimmedName != lastGeneratedName
    else { return }

    lastGeneratedName = trimmedName
    isGeneratingSymbol = true
    Task {
      if let symbol = await iconSuggester.suggestSymbol(for: trimmedName) {
        item.symbolName = symbol
      }
      isGeneratingSymbol = false
    }
  }

  private func suggestSymbol() {
    let name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !name.isEmpty else { return }

    lastGeneratedName = name
    isGeneratingSymbol = true
    Task {
      if let symbol = await iconSuggester.suggestSymbol(for: name) {
        item.symbolName = symbol
        userDidSelectSymbol = true
      }
      isGeneratingSymbol = false
    }
  }

  private func saveItem() {
    var newItem = item
    newItem.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
    newItem.notes = item.notes.trimmingCharacters(in: .whitespacesAndNewlines)
    do {
      let id = try database.saveNewItem(
        &newItem,
        expirationDates: expirationDates
      )
      if !userDidSelectSymbol && newItem.name != lastGeneratedName {
        let name = newItem.name
        Task {
          guard let symbol = await iconSuggester.suggestSymbol(for: name) else { return }
          do {
            try database.updateSymbol(id: id, symbolName: symbol)
          } catch {
            failureReporter.report(.saveIcon, error)
          }
        }
      }
    } catch {
      failureReporter.report(.addItem, error)
    }
  }
}
