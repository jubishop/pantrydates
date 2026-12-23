// Copyright Justin Bishop, 2026

// What the app's screens work with.
public struct Services: Sendable {
  public let database: AppDatabase
  public let drawings: Drawings
  public let reporter: any FailureReporter

  public init(database: AppDatabase, drawings: Drawings, reporter: any FailureReporter) {
    self.database = database
    self.drawings = drawings
    self.reporter = reporter
  }
}
