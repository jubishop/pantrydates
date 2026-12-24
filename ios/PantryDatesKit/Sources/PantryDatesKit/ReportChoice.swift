// Copyright Justin Bishop, 2026

import Foundation

// Whether the app sends its problem reports: crashes, hangs, and errors. Feedback goes either way,
// since someone sends each message.
public enum ReportChoice: Codable, Equatable, Sendable {
  // `since` is when someone last turned reports back on. iOS can hand over its report of an earlier
  // run days later, so none from before then goes.
  case on(since: Date?)
  case off
}

// Keeps the choice from one launch to the next. It is a file because, unlike UserDefaults, a file
// says when it can't be read, as before a restarted device is first unlocked.
public struct ReportChoiceFile: Sendable {
  private let url: URL
  private let log: FailureLog

  public init(url: URL) {
    self.init(url: url, log: FailureLog())
  }

  init(url: URL, log: FailureLog) {
    self.url = url
    self.log = log
  }

  // Reports are on until someone turns them off, and off while the app can't tell.
  public func read() -> ReportChoice {
    do {
      return try JSONDecoder().decode(ReportChoice.self, from: Data(contentsOf: url))
    } catch CocoaError.fileReadNoSuchFile {
      return .on(since: nil)
    } catch {
      log.report(.readReportChoice, error)
      return .off
    }
  }

  func write(_ choice: ReportChoice) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    try JSONEncoder().encode(choice).write(to: url, options: .atomic)
  }
}
