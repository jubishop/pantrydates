// Copyright Justin Bishop, 2026

import Foundation
import GRDB

// Gives every food the drawing that matches its name, after the food is saved, so nothing waits for
// it: a food just added or renamed, those an old version kept, and, when a release brings a new set
// of drawings, every food whose drawing no person chose. It works only while the app is active, one
// food at a time. Until a food has a drawing it shows the grocery bag. While the model is
// unavailable, it draws only the foods the set lists by name, and leaves the rest for when the model
// is back.
@MainActor
final class FoodIllustrator {
  private let services: Services
  private var observation: AnyDatabaseCancellable?
  private var isActive = false
  // Foods the model failed on, which wait until the app is next active.
  private var failed: Set<Int64> = []
  // A busy model fails on food after food, which is one failure to report.
  private var hasReportedModel = false
  // The work under way, which tests wait for.
  private(set) var work: Task<Void, Never>?

  init(services: Services) {
    self.services = services
  }

  // Starts when the app becomes active, trying again the foods that failed, and stops after the food
  // under way when it no longer is.
  func setActive(_ active: Bool) {
    isActive = active
    guard active else { return }
    failed = []
    hasReportedModel = false
    if observation == nil {
      let catalog = services.drawings.catalogID
      observation = services.database.observe(
        { db in try AppDatabase.undrawnFoods(db, catalog: catalog) },
        onError: { [services] error in services.reporter.report(.saveDrawing, error) },
        onChange: { [weak self] _ in self?.resume() }
      )
    }
    resume()
  }

  private func resume() {
    guard isActive, work == nil else { return }
    work = Task { [weak self] in
      while let self, let food = next() {
        await illustrate(food)
      }
      self?.work = nil
    }
  }

  // The next food, read from the database each time, since what the observation last saw can be from
  // before the last drawing.
  private func next() -> AppDatabase.UndrawnFood? {
    guard isActive else { return nil }
    do {
      let catalog = services.drawings.catalogID
      return try services.database.writer
        .read { db in try AppDatabase.undrawnFoods(db, catalog: catalog) }
        .first { !failed.contains($0.id) }
    } catch {
      services.reporter.report(.saveDrawing, error)
      return nil
    }
  }

  private func illustrate(_ food: AppDatabase.UndrawnFood) async {
    let drawings = services.drawings
    let pick: DrawingPick
    do {
      switch try await drawings.answer(for: food.name) {
      case .drawing(let drawing): pick = drawings.pick(drawing)
      case .noMatch: pick = drawings.pick(nil)
      case .modelUnavailable:
        failed.insert(food.id)
        return
      }
    } catch {
      failed.insert(food.id)
      if !hasReportedModel { services.reporter.report(.pickDrawing, error) }
      hasReportedModel = true
      return
    }
    do {
      try services.database.save(pick, for: food.id)
    } catch {
      failed.insert(food.id)
      services.reporter.report(.saveDrawing, error)
    }
  }
}
