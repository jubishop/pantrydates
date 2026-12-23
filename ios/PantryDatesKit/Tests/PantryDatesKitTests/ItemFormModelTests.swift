// Copyright Justin Bishop, 2026

import ClipArt
import Foundation
import Testing

@testable import PantryDatesKit

@MainActor
struct ItemFormModelTests {
  private let kitchen: Kitchen

  init() throws {
    kitchen = try Kitchen()
  }

  private func newItem() -> ItemFormModel {
    ItemFormModel(adding: ItemDraft(), services: kitchen.services)
  }

  private func edit(_ id: UUID) throws -> ItemFormModel {
    ItemFormModel(editing: try kitchen.item(id), services: kitchen.services)
  }

  @Test func addsAnItem() throws {
    let form = newItem()
    #expect(!form.canSave && !form.hasChanges)
    #expect(form.draft.dates.map(\.day) == [.today])
    form.draft.name = " Milk\n"
    form.draft.note = " Whole "
    form.draft.isFlagged = true
    form.draft.place = .fridge
    form.draft.dates[0].day = december(20)
    form.addDate()
    form.draft.dates[1].day = december(9)
    #expect(form.hasChanges)

    form.save()

    #expect(form.isSaved)
    let milk = try #require(try kitchen.current.first)
    #expect(milk.food.name == "Milk" && milk.note == "Whole")
    #expect(milk.isFlagged && milk.place == .fridge)
    #expect(milk.days == [december(9), december(20)])
  }

  @Test func waitsForAName() throws {
    let form = newItem()
    form.draft.name = " \n"
    form.save()
    #expect(!form.canSave && !form.isSaved)
    #expect(try kitchen.current.isEmpty)
  }

  // A double tap on Save reaches a form that is already closing.
  @Test func savesOnlyOnce() throws {
    var form = newItem()
    form.draft.name = "Milk"
    form.save()
    form.save()
    #expect(try kitchen.current.count == 1)

    form = try edit(try #require(try kitchen.current.first).id)
    form.addDate()
    form.save()
    form.save()
    #expect(try kitchen.current.first?.dates.count == 2)
  }

  // MARK: Suggestions

  // From current and finished food, wherever the text is in the name, the most often added first.
  @Test func suggestsEveryFoodWhoseNameHasTheText() throws {
    try kitchen.finish(try kitchen.add("Oatmeal", december(1)))
    try kitchen.finish(try kitchen.add("Oatmeal", december(2)))
    try kitchen.add("Vanilla Oat Milk", december(9))
    try kitchen.add("Eggs", december(9))
    let form = newItem()
    #expect(form.suggestions.isEmpty)

    form.draft.name = "OAT"
    #expect(form.suggestions.map(\.food.name) == ["Oatmeal", "Vanilla Oat Milk"])
    form.draft.name = "oat m"
    #expect(form.suggestions.map(\.food.name) == ["Vanilla Oat Milk"])
    form.draft.name = "oat x"
    #expect(form.suggestions.isEmpty)
  }

  // Deleting food, current or finished, takes it off its list and not out of the suggestions, where
  // it keeps its rank, place, and drawing.
  @Test func suggestsFoodThatWasDeleted() throws {
    try kitchen.add("Oat Bread", december(9))
    let first = try kitchen.add("Oat Milk", place: .fridge, december(1))
    try kitchen.finish(first)
    try kitchen.database.delete(entry: try #require(try kitchen.finished.first).id)
    let second = try kitchen.add(
      "Oat Milk",
      place: .fridge,
      drawing: .chosen(key: "coffee"),
      december(9),
      december(20)
    )
    try kitchen.database.delete(item: second)
    try kitchen.add("Oat Bars", december(9))
    #expect(try kitchen.current.count == 2 && kitchen.finished.isEmpty)

    let form = newItem()
    form.draft.name = "oat"
    #expect(form.suggestions.map(\.food.name) == ["Oat Milk", "Oat Bars", "Oat Bread"])
    form.take(try #require(form.suggestions.first))
    #expect(form.draft.place == .fridge && form.drawing.key == "coffee")
  }

  // Deleting a misspelled food leaves it suggested until it is forgotten, which food in either list
  // can't be.
  @Test func forgetsOnlyFoodThatWasDeleted() throws {
    try kitchen.database.delete(item: try kitchen.add("Oat Mlik", december(9)))
    try kitchen.add("Oat Bread", december(9))
    try kitchen.finish(try kitchen.add("Oatmeal", december(9)))
    let form = newItem()
    form.draft.name = "oat"
    #expect(form.suggestions.map(\.food.name) == ["Oatmeal", "Oat Bread", "Oat Mlik"])
    #expect(form.suggestions.map(\.isListed) == [true, true, false])

    for suggestion in form.suggestions { form.forget(suggestion) }

    #expect(form.suggestions.map(\.food.name) == ["Oatmeal", "Oat Bread"])
    #expect(try kitchen.foodNames == ["Oat Bread", "Oatmeal"])
    #expect(form.problem == nil && form.draft.name == "oat")
    #expect(try kitchen.current.count == 1 && kitchen.finished.count == 1)
  }

  @Test func saysWhenAFoodCannotBeForgotten() throws {
    try kitchen.database.delete(item: try kitchen.add("Oat Mlik", december(9)))
    let form = newItem()
    form.draft.name = "oat"
    try kitchen.breakDatabase()
    form.forget(try #require(form.suggestions.first))
    #expect(form.problem != nil && form.suggestions.count == 1)
    #expect(kitchen.failures.reported == [.forgetFood])
  }

  @Test func suggestsOnlyAFew() throws {
    for number in 1...8 { try kitchen.add("Oat \(number)", december(9)) }
    let form = newItem()
    form.draft.name = "oat"
    #expect(form.suggestions.map(\.food.name) == ["Oat 8", "Oat 7", "Oat 6", "Oat 5", "Oat 4"])
  }

  @Test func takingASuggestionFillsInTheFoodAndNothingElse() throws {
    try kitchen.finish(
      try kitchen.add(
        "Oat Milk",
        note: "Vanilla",
        flagged: true,
        place: .fridge,
        drawing: .chosen(key: "coffee"),
        december(1)
      )
    )
    let form = newItem()
    form.draft.name = "oat"
    form.draft.note = "Unsweetened"
    form.draft.dates[0].day = december(20)

    form.take(try #require(form.suggestions.first))

    #expect(form.draft.name == "Oat Milk")
    #expect(form.drawing.key == "coffee")
    #expect(form.draft.place == .fridge)
    #expect(form.draft.note == "Unsweetened" && !form.draft.isFlagged)
    #expect(form.draft.dates.map(\.day) == [december(20)])
    #expect(form.suggestions.isEmpty)
    // Typing on brings them back.
    form.draft.name = "Oat Mil"
    #expect(form.suggestions.map(\.food.name) == ["Oat Milk"])

    form.draft.name = "Oat Milk"
    form.save()
    let milk = try #require(try kitchen.current.first)
    #expect(milk.food.drawing == "coffee" && milk.food.choseDrawing)
  }

  @Test func editingSuggestsNothing() throws {
    try kitchen.add("Oat Milk", december(9))
    let form = try edit(try kitchen.add("Oat", december(9)))
    form.draft.name = "oat m"
    #expect(form.suggestions.isEmpty)
  }

  // MARK: Drawings

  @Test func showsAListedNamesDrawingAtOnceAndSavesIt() throws {
    let form = newItem()
    #expect(form.drawing.key == "grocery-bag")
    form.draft.name = "bananas"
    #expect(form.drawing.key == "bananas")
    form.save()
    #expect(try kitchen.food("bananas").drawing == "bananas")
    #expect(try !kitchen.food("bananas").choseDrawing)
  }

  @Test func showsTheModelsDrawingOnceItAnswers() async throws {
    let form = newItem()
    form.draft.name = SampleArtModel.brand
    #expect(form.drawing.key == "grocery-bag")
    await form.pickDrawing(after: .zero)
    #expect(form.drawing.key == "soda")
    form.draft.name = "\(SampleArtModel.brand) Zero"
    #expect(form.drawing.key == "grocery-bag")
    form.draft.name = SampleArtModel.brand
    form.save()
    #expect(try kitchen.food(SampleArtModel.brand).drawing == "soda")
  }

  // Saving never waits: the food is saved with no drawing, for the illustrator to draw later.
  @Test func savesBeforeTheModelAnswers() async throws {
    let form = newItem()
    form.draft.name = SampleArtModel.brand
    let picking = Task { await form.pickDrawing(after: .seconds(600)) }
    await Task.yield()
    form.save()
    #expect(form.isSaved)
    picking.cancel()
    await picking.value
    #expect(try kitchen.food(SampleArtModel.brand).drawing == nil)
    #expect(kitchen.failures.reported.isEmpty)
    let illustrator = FoodIllustrator(services: kitchen.services)
    illustrator.setActive(true)
    await illustrator.work?.value
    #expect(try kitchen.food(SampleArtModel.brand).drawing == "soda")
  }

  @Test func aChosenDrawingStaysThroughARename() throws {
    let id = try kitchen.add("Bananas", december(9))
    var form = try edit(id)
    form.chooseDrawing()
    let chooser = try #require(form.chooser)
    #expect(chooser.chosen == "bananas")
    chooser.choose(kitchen.services.drawings.drawing("apples"))
    #expect(form.chooser == nil)
    #expect(form.drawing.key == "apples")
    form.save()

    form = try edit(id)
    form.draft.name = "Coffee"
    #expect(form.drawing.key == "apples")
    form.save()

    let food = try kitchen.item(id).food
    #expect(food.name == "Coffee" && food.drawing == "apples" && food.choseDrawing)
  }

  @Test func anAutomaticDrawingIsPickedAgainAfterARename() throws {
    let id = try kitchen.add("Bananas", december(9))
    try kitchen.database.save(
      kitchen.services.drawings.pick(kitchen.services.drawings.drawing("bananas")),
      for: try kitchen.food("Bananas").id
    )
    let form = try edit(id)
    #expect(form.drawing.key == "bananas")
    form.draft.name = "Coffee"
    #expect(form.drawing.key == "coffee")
    form.save()
    #expect(try kitchen.item(id).food.drawing == "coffee")
    #expect(try !kitchen.item(id).food.choseDrawing)
  }

  // MARK: Editing

  @Test func editsDatesOneByOne() throws {
    let id = try kitchen.add("Milk", december(9), december(20))
    let form = try edit(id)
    #expect(!form.hasChanges)
    form.removeDate(form.draft.dates[0])
    #expect(!form.canRemoveDates)
    // The last one stays.
    form.removeDate(form.draft.dates[0])
    #expect(form.draft.dates.map(\.day) == [december(20)])
    form.addDate()
    form.draft.dates[1].day = december(24)
    form.save()

    #expect(try kitchen.item(id).days == [december(20), december(24)])
    #expect(try kitchen.finished.isEmpty)
  }

  @Test func saysWhenTheItemIsGone() throws {
    let id = try kitchen.add("Milk", december(9))
    let form = try edit(id)
    try kitchen.database.delete(item: id)
    form.draft.note = "Whole"
    form.save()
    #expect(!form.isSaved)
    #expect(form.problem == "This food is no longer in your pantry or fridge.")
    #expect(kitchen.failures.reported.isEmpty)
  }

  // The form stays open with everything in it.
  @Test func reportsWhatItCouldNotSave() throws {
    let form = newItem()
    form.draft.name = "Milk"
    try kitchen.breakDatabase()
    form.save()
    #expect(!form.isSaved)
    #expect(form.problem != nil)
    #expect(form.draft.name == "Milk")
    #expect(kitchen.failures.reported == [.addItem])
  }
}
