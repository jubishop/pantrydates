// Copyright Justin Bishop, 2026

import ClipArt
import Foundation
import GRDB
import Testing

@testable import PantryDatesKit

// A model that knows some products, counts what it is asked, and can be missing or fail.
private actor TestArtModel: ArtModel {
  enum Status: Sendable { case ready, missing, failing }

  nonisolated let isAvailable: Bool
  private let products: [String: String]
  private var status: Status
  private(set) var asked: [String] = []

  init(_ status: Status = .ready, products: [String: String] = [:]) {
    isAvailable = status != .missing
    self.status = status
    self.products = products
  }

  func recover() { status = .ready }

  func product(named name: String) async throws -> String? {
    asked.append(name)
    if status == .failing { throw CocoaError(.featureUnsupported) }
    return products[name]
  }

  func choice(
    for name: String,
    product: String?,
    among candidates: [ClipArtCatalog.Drawing]
  ) async throws -> ClipArtCatalog.Drawing? { nil }
}

@MainActor
struct DrawingTests {
  private func illustrate(_ kitchen: Kitchen) async {
    let illustrator = FoodIllustrator(services: kitchen.services)
    illustrator.setActive(true)
    await illustrator.work?.value
  }

  // By the set's own names first, then the model's, and the grocery bag for the rest.
  @Test func drawsEveryFoodThatHasNoDrawing() async throws {
    let model = TestArtModel(products: ["Sample Cola": "soda"])
    let kitchen = try Kitchen(model: model)
    try kitchen.add("Oat milk", december(9))
    try kitchen.add("Sample Cola", december(9))
    try kitchen.finish(try kitchen.add("Mystery", december(9)))

    await illustrate(kitchen)

    #expect(try kitchen.food("Oat milk").drawing == "oat-milk")
    #expect(try kitchen.food("Sample Cola").drawing == "soda")
    let mystery = try kitchen.food("Mystery")
    #expect(mystery.drawing == nil)
    #expect(kitchen.services.drawings.drawing(mystery.drawing).key == "grocery-bag")
    #expect(await model.asked == ["Sample Cola", "Mystery"])

    // It asks about none of them again.
    await illustrate(kitchen)
    #expect(await model.asked.count == 2)
    #expect(kitchen.failures.reported.isEmpty)
  }

  // What is in the pantry or fridge comes first, and deleted food, which is only suggested, last.
  @Test func drawsDeletedFoodLast() async throws {
    let model = TestArtModel()
    let kitchen = try Kitchen(model: model)
    try kitchen.add("Sample Current", december(9))
    try kitchen.finish(try kitchen.add("Sample Finished", december(9)))
    try kitchen.database.delete(item: try kitchen.add("Sample Deleted", december(9)))

    await illustrate(kitchen)

    #expect(await model.asked == ["Sample Current", "Sample Finished", "Sample Deleted"])
  }

  // A food someone adds while the app is open gets its drawing with no one asking.
  @Test func drawsAFoodAsItIsAdded() async throws {
    let kitchen = try Kitchen()
    let illustrator = FoodIllustrator(services: kitchen.services)
    illustrator.setActive(true)
    await illustrator.work?.value

    try kitchen.add("Bananas", december(9))
    while illustrator.work == nil { await Task.yield() }
    await illustrator.work?.value

    #expect(try kitchen.food("Bananas").drawing == "bananas")
  }

  @Test func withoutTheModelDrawsOnlyWhatTheSetNames() async throws {
    let kitchen = try Kitchen(model: TestArtModel(.missing))
    try kitchen.add("Bananas", december(9))
    try kitchen.add("Sample Cola", december(9))

    await illustrate(kitchen)

    #expect(try kitchen.food("Bananas").drawing == "bananas")
    #expect(try kitchen.food("Sample Cola").drawing == nil)
    #expect(kitchen.failures.reported.isEmpty)
    // Its answer is still to come, for when the device has the model.
    let waiting = try await kitchen.database.writer.read {
      [id = kitchen.services.drawings.catalogID] in
      try AppDatabase.undrawnFoods($0, catalog: id)
    }
    #expect(waiting.map(\.name) == ["Sample Cola"])
  }

  @Test func triesAFailedFoodAgainWhenTheAppIsNextActive() async throws {
    let model = TestArtModel(.failing, products: ["Sample Cola": "soda"])
    let kitchen = try Kitchen(model: model)
    try kitchen.add("Sample Cola", december(9))
    try kitchen.add("Sample Gadget", december(9))
    let illustrator = FoodIllustrator(services: kitchen.services)
    illustrator.setActive(true)
    await illustrator.work?.value
    #expect(await model.asked.count == 2)
    #expect(kitchen.failures.reported == [.pickDrawing])
    #expect(try kitchen.food("Sample Cola").drawing == nil)

    await model.recover()
    illustrator.setActive(false)
    illustrator.setActive(true)
    await illustrator.work?.value
    #expect(try kitchen.food("Sample Cola").drawing == "soda")
  }

  @Test func neverReplacesADrawingAPersonChose() async throws {
    let kitchen = try Kitchen()
    try kitchen.add("Bananas", drawing: .chosen(key: "apples"), december(9))
    await illustrate(kitchen)
    #expect(try kitchen.food("Bananas").drawing == "apples")
    #expect(try kitchen.food("Bananas").choseDrawing)
  }

  // Another release's set can have a better drawing, or none, which leaves the last.
  @Test func looksAgainInANewSet() async throws {
    let kitchen = try Kitchen()
    try kitchen.add("Bananas", december(9))
    try kitchen.add("Mystery", december(9))
    for name in ["Bananas", "Mystery"] {
      let last = DrawingPick(key: "bread", catalog: "last release")
      try kitchen.database.save(last, for: try kitchen.food(name).id)
    }

    await illustrate(kitchen)

    #expect(try kitchen.food("Bananas").drawing == "bananas")
    #expect(try kitchen.food("Mystery").drawing == "bread")
  }

  @Test func offersOnlyWhatExpires() throws {
    let drawings = try sampleDrawings()
    let offered = drawings.catalog.categories.flatMap(\.drawings)
    #expect(offered.count { $0.expires } == offered.count)
    #expect(drawings.listed("Toilet paper") == nil)
    #expect(drawings.listed("bananas")?.key == "bananas")
  }

  @Test(arguments: [true, false])
  func theChooserStartsWithTheClosestDrawings(hasModel: Bool) async throws {
    let model = TestArtModel(hasModel ? .ready : .missing)
    let kitchen = try Kitchen(model: model)
    var chosen: String?
    let chooser = DrawingChooserModel(
      name: " Vanilla oat milk ",
      chosen: "grocery-bag",
      services: kitchen.services
    ) { chosen = $0.key }

    await chooser.findClosest()

    #expect(chooser.closest.first?.key == "oat-milk")
    #expect(chooser.closest.count > 1)
    #expect(await model.asked == (hasModel ? ["Vanilla oat milk"] : []))
    chooser.search = "banana"
    #expect(chooser.categories.flatMap(\.drawings).contains { $0.key == "bananas" })
    chooser.search = "toilet"
    #expect(chooser.categories.isEmpty)
    chooser.choose(try #require(chooser.closest.first))
    #expect(chosen == "oat-milk")
  }
}
