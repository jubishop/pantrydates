// Copyright Justin Bishop, 2026

import Observation

// The app as it opens its database: ready, or stopped with a problem that its screen explains. Once
// it is ready, this also runs what goes on in the background of every window.
@MainActor
@Observable
public final class LaunchModel {
  public enum State {
    case ready(Services)
    case failed(Problem)
  }

  public struct Problem: Equatable, Sendable {
    public let title: String
    public let explanation: String
    // The error's domain and code, to tell the developer.
    public let detail: String
  }

  public private(set) var state: State
  private let drawings: Drawings
  private let reporter: any FailureReporter
  private let openDatabase: @MainActor () throws -> AppDatabase
  private var isActive = false
  // Draws the foods, once the database is open.
  @ObservationIgnored private(set) var illustrator: FoodIllustrator?

  public init(
    drawings: Drawings,
    reporter: any FailureReporter,
    openDatabase: @escaping @MainActor () throws -> AppDatabase
  ) {
    self.drawings = drawings
    self.reporter = reporter
    self.openDatabase = openDatabase
    state = Self.open(openDatabase, drawings: drawings, reporter: reporter)
  }

  public func tryAgain() {
    state = Self.open(openDatabase, drawings: drawings, reporter: reporter)
    setActive(isActive)
  }

  // Follows whether any of the app's windows is in front. While one is, foods get their drawings.
  public func setActive(_ active: Bool) {
    isActive = active
    guard case .ready(let services) = state else { return }
    let illustrator = illustrator ?? FoodIllustrator(services: services)
    self.illustrator = illustrator
    illustrator.setActive(active)
    guard active else { return }
    do {
      try services.database.deleteOldCopies()
    } catch {
      reporter.report(.deleteOldCopies, error)
    }
  }

  private static func open(
    _ openDatabase: () throws -> AppDatabase,
    drawings: Drawings,
    reporter: any FailureReporter
  ) -> State {
    do {
      return .ready(
        Services(database: try openDatabase(), drawings: drawings, reporter: reporter)
      )
    } catch let failure as DatabaseUpdate.Failure {
      reporter.report(.updateDatabase, failure.reason)
      return .failed(
        Problem(
          title: "Your Food Couldn't Be Updated",
          explanation: "This version of Pantry Dates keeps food in a new way, and couldn't move "
            + "yours over. Nothing was changed or lost. Check that there is free space, then try "
            + "again.",
          detail: AppFailure.detail(failure.reason)
        )
      )
    } catch {
      reporter.report(.launch, error)
      return .failed(
        Problem(
          title: "Your Food Couldn't Be Opened",
          explanation: "Pantry Dates couldn't open the file that holds your food. Try again, or "
            + "restart your device.",
          detail: AppFailure.detail(error)
        )
      )
    }
  }
}
