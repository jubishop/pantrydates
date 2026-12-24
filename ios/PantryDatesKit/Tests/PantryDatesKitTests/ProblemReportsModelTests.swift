// Copyright Justin Bishop, 2026

import AppTelemetry
import Foundation
import Synchronization
import Testing

@testable import PantryDatesKit

// Pantry Dates Dev's switch, whose reporter never starts Sentry.
@MainActor
struct ProblemReportsModelTests {
  private func model(_ file: ReportChoiceFile, log: FailureLog = FailureLog()) throws
    -> ProblemReportsModel
  {
    let choice = file.read()
    let reporter = SentryReporter.start(
      try SentryReporterTests.configuration("dev"),
      choice: choice,
      dsn: SentryReporter.dsn,
      inSimulator: true,
      log: log
    )
    return ProblemReportsModel(choice: choice, file: file, reporter: reporter)
  }

  @Test func staysAsSomeoneLeftIt() throws {
    try withTemporaryDirectory { directory in
      let file = ReportChoiceFile(url: directory.appending(path: "report-choice.json"))
      #expect(file.read() == .on(since: nil))

      let first = try model(file)
      #expect(first.isOn)
      first.isOn = false
      #expect(file.read() == .off)

      let second = try model(file)
      #expect(!second.isOn)
      let before = Date()
      second.isOn = true
      #expect(second.problem == nil)
      guard case .on(let since) = file.read() else {
        Issue.record("It stayed off")
        return
      }
      #expect(try #require(since) >= before)
      #expect(try model(file).isOn)
    }
  }

  // The app can't tell what someone chose, so it sends nothing.
  @Test func isOffWhileTheChoiceCannotBeRead() throws {
    try withTemporaryDirectory { directory in
      let lines = Mutex<[String]>([])
      let url = directory.appending(path: "report-choice.json")
      try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
      let log = FailureLog { line in lines.withLock { $0.append(line) } }

      #expect(ReportChoiceFile(url: url, log: log).read() == .off)

      #expect(lines.withLock { $0 }.count == 1)
      #expect(lines.withLock { $0 }.first?.hasPrefix("ReadReportChoiceFailure: ") == true)
    }
  }

  @Test func saysWhenTheChoiceCannotBeSaved() throws {
    try withTemporaryDirectory { directory in
      let lines = Mutex<[String]>([])
      let url = directory.appending(path: "folder/report-choice.json")
      let file = ReportChoiceFile(url: url)
      let model = try model(file, log: FailureLog { line in lines.withLock { $0.append(line) } })
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      try Data().write(to: directory.appending(path: "folder"))

      model.isOn = false

      #expect(!model.isOn)
      #expect(model.problem?.contains("couldn't be saved") == true)
      #expect(lines.withLock { $0 }.first?.hasPrefix("SaveReportChoiceFailure: ") == true)
    }
  }
}
