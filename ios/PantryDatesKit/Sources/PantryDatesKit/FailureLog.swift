// Copyright Justin Bishop, 2026

import OSLog

// The app's log on the device, which holds only its failures. Nothing else in the app logs, so no
// food's name or notes can reach a log.
public struct FailureLog: FailureReporter {
  private let write: @Sendable (String) -> Void

  public init() {
    let logger = Logger(subsystem: "com.artisanalsoftware.pantrydates", category: "failures")
    self.init { line in logger.error("\(line, privacy: .public)") }
  }

  init(write: @escaping @Sendable (String) -> Void) {
    self.write = write
  }

  public func report(_ failure: AppFailure, _ error: any Error) {
    write("\(failure.rawValue): \(AppFailure.detail(error))")
  }
}
