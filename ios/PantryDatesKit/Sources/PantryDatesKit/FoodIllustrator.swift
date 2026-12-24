// Copyright Justin Bishop, 2026

import Foundation
import FoundationModels
import GRDB

// Gives every food the drawing that matches its name, after the food is saved, so nothing waits for
// it: a food just added or renamed, those an old version kept, and, when a release brings a new set
// of drawings, every food whose drawing no person chose. It works only while the app is active, one
// food at a time. Until a food has a drawing it shows the grocery bag. While the model is
// unavailable, or has had too many requests, it draws only the foods the set lists by name, and
// leaves the rest for when the model is back.
@MainActor
final class FoodIllustrator {
  // How long to leave the model alone once it has had too many requests: longer each time in a row,
  // and then the longest each time.
  static let waits: [Duration] = [.seconds(30), .seconds(60), .seconds(120), .seconds(240)]

  private let services: Services
  private let waits: [Duration]
  private var observation: AnyDatabaseCancellable?
  private var isActive = false
  // Foods the model failed on, which wait until the app is next active.
  private var failed: Set<Int64> = []
  // A busy model fails on food after food, which is one failure to report.
  private var hasReportedModel = false
  // How many times in a row the model has had too many requests.
  private var limits = 0
  // Leaves the model alone until it can take more requests, which tests wait for.
  private(set) var wait: Task<Void, Never>?
  // The work under way, which tests wait for.
  private(set) var work: Task<Void, Never>?

  init(services: Services, waits: [Duration] = FoodIllustrator.waits) {
    self.services = services
    self.waits = waits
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
        .first { food in
          !failed.contains(food.id) && (wait == nil || services.drawings.listed(food.name) != nil)
        }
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
      // The set's own names say nothing of the model.
      if drawings.listed(food.name) == nil { limits = 0 }
    } catch {
      if case LanguageModelError.rateLimited(let limit) = error {
        limits += 1
        leaveModelAlone(until: limit.resetDate)
        // Only a limit that outlasts every wait is a failure.
        if limits <= waits.count { return }
      } else {
        failed.insert(food.id)
      }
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

  // Goes on with the foods that need the model after the wait that `limits` calls for, or at the time
  // the model gave if that is later.
  private func leaveModelAlone(until reset: Date?) {
    var delay = waits[min(limits, waits.count) - 1]
    if let reset { delay = max(delay, .seconds(reset.timeIntervalSinceNow)) }
    wait = Task { [weak self] in
      do {
        try await Task.sleep(for: delay)
      } catch {
        return
      }
      self?.wait = nil
      self?.resume()
    }
  }
}
