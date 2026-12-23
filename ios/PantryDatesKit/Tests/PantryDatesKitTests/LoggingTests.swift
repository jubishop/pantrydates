// Copyright Justin Bishop, 2026

import Foundation
import Testing

@testable import PantryDatesKit

// Only `FailureLog` and `SentryReporter` may write what leaves the app, and their tests hold them
// to a failure's name and its error's domain and code.
struct LoggingTests {
  @Test func nothingElseLogsOrReports() throws {
    let ios = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
      .deletingLastPathComponent().deletingLastPathComponent()
    let writers = ["FailureLog.swift", "SentryReporter.swift"]
    let writes =
      /\b(?:print|debugPrint|dump|NSLog|os_log|Logger|OSLog|SentrySDK|fputs|FileHandle)\b\s*[(.]/
    var read = 0
    for folder in ["PantryDates", "PantryDatesKit/Sources"] {
      let files = try #require(
        FileManager.default.enumerator(
          at: ios.appending(path: folder),
          includingPropertiesForKeys: nil
        )
      )
      for case let file as URL in files where file.pathExtension == "swift" {
        read += 1
        if writers.contains(file.lastPathComponent) { continue }
        let source = try String(contentsOf: file, encoding: .utf8)
        #expect(source.firstMatch(of: writes) == nil, "\(file.lastPathComponent) logs")
      }
    }
    // The app and the package each hold several files.
    #expect(read > 20)
  }
}
