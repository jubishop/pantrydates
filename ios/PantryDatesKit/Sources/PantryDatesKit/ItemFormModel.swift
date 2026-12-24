// Copyright Justin Bishop, 2026

import ClipArt
import Foundation
import FoundationModels
import Observation

// The form that adds an item or edits one: its name, with suggestions from every food added before,
// its drawing, place, flag, and note, and the dates it expires.
@MainActor
@Observable
public final class ItemFormModel: Identifiable {
  public enum Purpose: Equatable, Sendable {
    case add
    case edit
  }

  // The most suggestions the form shows, which leaves them all above an iPhone's keyboard.
  static let suggestionLimit = 5

  public let purpose: Purpose
  public var draft: ItemDraft
  // The screen that chooses another drawing, while it shows.
  public var chooser: DrawingChooserModel?
  // What went wrong with a change, for an alert.
  public var problem: String?
  // Turns true once the form has saved, to close it.
  public private(set) var isSaved = false
  private let item: UUID?
  private let original: ItemDraft
  private var removedEntries: [Int64] = []
  // Every food added before, by the name that matches it, and in the order to suggest them.
  private var knownFoods: [String: KnownFood] = [:]
  private var suggestionOrder: [KnownFood] = []
  // The suggestion taken, which stops the suggestions until the name changes.
  private var takenName: String?
  // The model's pick for a name the form had.
  private var pick: (matchName: String, pick: DrawingPick)?
  private let services: Services

  init(adding draft: ItemDraft, services: Services) {
    var draft = draft
    if draft.dates.isEmpty { draft.dates = [ItemDraft.DraftDate(day: .today)] }
    purpose = .add
    item = nil
    original = draft
    self.draft = draft
    self.services = services
    // An item added again keeps its name, which needs no suggestions.
    takenName = draft.name.isEmpty ? nil : draft.name
    loadFoods()
  }

  init(editing item: CurrentItem, services: Services) {
    let draft = ItemDraft(
      name: item.food.name,
      note: item.note,
      isFlagged: item.isFlagged,
      place: item.place,
      dates: item.dates.map { ItemDraft.DraftDate(entry: $0.id, day: $0.expiration.day) },
      drawing: item.food.choseDrawing ? .chosen(key: item.food.drawing ?? "") : .automatic(nil)
    )
    purpose = .edit
    self.item = item.id
    original = draft
    self.draft = draft
    self.services = services
    loadFoods()
  }

  private func loadFoods() {
    do {
      suggestionOrder = try services.database.knownFoods()
      knownFoods = Dictionary(
        suggestionOrder.map { (FoodName.matching($0.food.name), $0) },
        uniquingKeysWith: { first, _ in first }
      )
    } catch {
      services.reporter.report(.loadFoods, error)
    }
  }

  // MARK: Name

  // The foods added before whose names contain what the person typed, for a new item.
  public var suggestions: [KnownFood] {
    let typed = FoodName.matching(draft.name)
    guard purpose == .add, !typed.isEmpty, draft.name != takenName else { return [] }
    return Array(
      suggestionOrder.lazy.filter { FoodName.matching($0.food.name).contains(typed) }
        .prefix(Self.suggestionLimit)
    )
  }

  public func drawing(of suggestion: KnownFood) -> ClipArtCatalog.Drawing {
    services.drawings.drawing(suggestion.food.drawing)
  }

  // Fills in a suggested food's name and drawing, and where it was last kept. The rest of the form
  // stays as the person left it.
  public func take(_ suggestion: KnownFood) {
    takenName = suggestion.food.name
    draft.name = suggestion.food.name
    draft.place = suggestion.place
    // The food's own, for as long as the form has its name.
    draft.drawing = .automatic(nil)
  }

  // Stops suggesting a food that was deleted from both lists, such as a misspelled one.
  public func forget(_ suggestion: KnownFood) {
    do {
      try services.database.forget(suggestion.food.id)
      loadFoods()
    } catch {
      services.reporter.report(.forgetFood, error)
      problem = AppFailure.forgetFood.explanation
    }
  }

  // MARK: Drawing

  // What the item shows once saved: the drawing the person chose, or the one its name has.
  public var drawing: ClipArtCatalog.Drawing {
    switch draft.drawing {
    case .chosen(let key): services.drawings.drawing(key)
    case .automatic: services.drawings.drawing(knownDrawing ?? currentPick?.key)
    }
  }

  // The drawing of the food that the form names, when it was added before and has one.
  private var knownDrawing: String? { knownFoods[FoodName.matching(draft.name)]?.food.drawing }

  // The app's pick for the name as it is now, when it needs no model or the model has answered.
  private var currentPick: DrawingPick? {
    if let listed = services.drawings.listed(draft.name) { return services.drawings.pick(listed) }
    guard let pick, pick.matchName == FoodName.matching(draft.name) else { return nil }
    return pick.pick
  }

  // Asks the model for the drawing of a name that nothing else has one for, once typing pauses.
  // Cancel it when the name changes. Saving doesn't wait for it.
  public func pickDrawing(after pause: Duration = .milliseconds(500)) async {
    let name = FoodName.trimmed(draft.name)
    guard case .automatic = draft.drawing, !name.isEmpty, knownDrawing == nil, currentPick == nil
    else { return }
    do {
      try await Task.sleep(for: pause)
      let answer = try await services.drawings.answer(for: name)
      guard !Task.isCancelled else { return }
      switch answer {
      case .drawing(let drawing): pick = (FoodName.matching(name), services.drawings.pick(drawing))
      case .noMatch: pick = (FoodName.matching(name), services.drawings.pick(nil))
      case .modelUnavailable: break
      }
    } catch LanguageModelError.rateLimited {
      // Once saved, the food gets its drawing when the model takes more requests.
    } catch {
      // Cancelling it makes the pause, or the model, fail.
      guard !Task.isCancelled else { return }
      services.reporter.report(.pickDrawing, error)
    }
  }

  public func chooseDrawing() {
    chooser = DrawingChooserModel(
      name: draft.name,
      chosen: drawing.key,
      services: services
    ) { [weak self] drawing in
      self?.draft.drawing = .chosen(key: drawing.key)
      self?.chooser = nil
    }
  }

  // MARK: Dates

  public var canRemoveDates: Bool { draft.dates.count > 1 }

  public func addDate() {
    draft.dates.append(ItemDraft.DraftDate(day: .today))
  }

  public func removeDate(_ date: ItemDraft.DraftDate) {
    guard canRemoveDates else { return }
    if let entry = date.entry { removedEntries.append(entry) }
    draft.dates.removeAll { $0.id == date.id }
  }

  // MARK: Saving

  public var canSave: Bool { !FoodName.trimmed(draft.name).isEmpty }

  // Whether closing the form would lose something.
  public var hasChanges: Bool { draft != original }

  // Saves once. A second tap can reach the button while the form closes.
  public func save() {
    guard canSave, !isSaved else { return }
    var saved = draft
    saved.name = FoodName.trimmed(draft.name)
    saved.note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
    if case .automatic = draft.drawing {
      saved.drawing = .automatic(knownDrawing == nil ? currentPick : nil)
    }
    do {
      if let item {
        try services.database.update(item, to: saved, removing: removedEntries)
      } else {
        try services.database.add(saved)
      }
      isSaved = true
    } catch AppDatabase.Failure.itemGone {
      problem = "This food is no longer in your pantry or fridge."
    } catch {
      let action: AppFailure = purpose == .add ? .addItem : .saveItem
      services.reporter.report(action, error)
      problem = action.explanation
    }
  }
}
