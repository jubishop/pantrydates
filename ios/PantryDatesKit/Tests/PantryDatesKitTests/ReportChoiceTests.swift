// Copyright Justin Bishop, 2026

import AppTelemetry
import Foundation
import Sentry
import Testing

@testable import PantryDatesKit

// What goes once someone turns problem reports off, read from what the real SDK sends. It shares the
// SDK with the reporter's other tests, so it runs among them.
extension SentryReporterTests {
  @MainActor @Suite(.serialized)
  struct ReportChoiceTests {
    private let capture = SentryCapture()

    private func start(
      _ choice: ReportChoice,
      configure: @escaping @Sendable (Options) -> Void = { _ in }
    ) throws -> SentryReporter {
      let capture = capture
      return SentryReporter.start(
        try SentryReporterTests.configuration("release"),
        choice: choice,
        dsn: capture.dsn,
        inSimulator: false,
        configure: {
          capture.configure($0)
          configure($0)
        }
      )
    }

    private var project: URL {
      get throws {
        let projects = try FileManager.default.contentsOfDirectory(
          at: capture.cache.appending(path: "io.sentry"),
          includingPropertiesForKeys: nil
        )
        return try #require(projects.first)
      }
    }

    private var crashReport: URL {
      capture.cache.appending(path: "SentryCrash/PantryDates/Reports/PantryDates-report-1.json")
    }

    // Leaves what the last run of the app can: a report and a message made offline, a crash, and a
    // termination by iOS that Sentry held back.
    private func leaveAnEarlierRun() throws {
      capture.setOffline(true)
      let reporter = try start(.on(since: nil))
      reporter.report(.export, CocoaError(.fileWriteOutOfSpace))
      try #require(reporter.feedback).send("Dates are hard to change")
      #expect(try capture.sent().isEmpty)
      #expect(try waiting().count == 2)
      SentrySDK.close()
      let held: [String: Any] = [
        "run_id": UUID().uuidString, "source": "watchdogTermination",
        "event": [
          "event_id": "0123456789abcdef0123456789abcdef", "timestamp": 1_798_000_000,
          "platform": "cocoa", "level": "fatal",
        ],
      ]
      try JSONSerialization.data(withJSONObject: held)
        .write(to: project.appending(path: "held-fatal-report.json"))
      try FileManager.default.createDirectory(
        at: crashReport.deletingLastPathComponent(),
        withIntermediateDirectories: true
      )
      try Data("{}".utf8).write(to: crashReport)
      capture.setOffline(false)
    }

    private func waiting() throws -> [URL] {
      try FileManager.default.contentsOfDirectory(
        at: project.appending(path: "envelopes"),
        includingPropertiesForKeys: nil
      )
    }

    // Sentry can store what it held only after reports go off, and then deletes it rather than send it.
    private func waitUntilNothingWaits() async throws {
      let deadline = ContinuousClock.now + .seconds(300)
      while try !waiting().isEmpty {
        guard ContinuousClock.now < deadline else { throw SentryCapture.Timeout() }
        try await Task.sleep(for: .milliseconds(50))
      }
    }

    private static func message(_ item: SentryCapture.Item) throws -> String? {
      let contexts = try item.json()["contexts"] as? [String: Any]
      return (contexts?["feedback"] as? [String: Any])?["message"] as? String
    }

    // The control for the next test: with reports on, all of it goes.
    @Test func sendsWhatAnEarlierRunLeftWhileOn() async throws {
      defer { capture.close() }
      try leaveAnEarlierRun()

      _ = try start(.on(since: nil))

      #expect(try await capture.items(ofType: "event", count: 2).count == 2)
      #expect(try await capture.items(ofType: "feedback").count == 1)
    }

    @Test func dropsWhatAnEarlierRunLeftWhileOff() async throws {
      defer { capture.close() }
      try leaveAnEarlierRun()

      _ = try start(.off)

      let feedback = try #require(try await capture.items(ofType: "feedback").first)
      #expect(try Self.message(feedback) == "Dates are hard to change")
      #expect(try capture.sent().map(\.type) == ["feedback"])
      #expect(!FileManager.default.fileExists(atPath: crashReport.path(percentEncoded: false)))
    }

    @Test func sendsOnlyFeedbackWhileOff() async throws {
      defer { capture.close() }
      // Sentry counts what it drops, unless told not to.
      let reporter = try start(.off) { $0.sendClientReports = true }

      reporter.report(.export, CocoaError(.fileWriteOutOfSpace))
      SentrySDK.capture(event: Event(level: .fatal))
      SentrySDK.addBreadcrumb(Breadcrumb(level: .info, category: "touch"))
      try #require(reporter.feedback).send("Dates are hard to change")

      let feedback = try #require(try await capture.items(ofType: "feedback").first)
      #expect(try Self.message(feedback) == "Dates are hard to change")
      #expect(try feedback.json()["breadcrumbs"] == nil)
      #expect(try capture.sent().map(\.type) == ["feedback"])
    }

    // The connection is back by the time someone turns reports off, when Sentry sends what waits.
    @Test func turningReportsOffDropsWhatWaits() async throws {
      defer { capture.close() }
      capture.setOffline(true)
      let reporter = try start(.on(since: nil))
      reporter.report(.export, CocoaError(.fileWriteOutOfSpace))
      try #require(reporter.feedback).send("Dates are hard to change")
      #expect(try capture.sent().isEmpty)
      #expect(try waiting().count == 2)
      capture.setOffline(false)
      // Sentry hasn't stored this one yet.
      reporter.report(.addItem, CocoaError(.fileWriteOutOfSpace))

      reporter.change(to: .off)
      reporter.report(.saveItem, CocoaError(.fileWriteOutOfSpace))

      let feedback = try #require(try await capture.items(ofType: "feedback").first)
      #expect(try Self.message(feedback) == "Dates are hard to change")
      try await waitUntilNothingWaits()
      #expect(try capture.sent().map(\.type) == ["feedback"])
    }

    // iOS can report a hang of an earlier run long after it, even one from while reports were off.
    @Test func turningReportsOnAgainSendsOnlyWhatComesAfter() async throws {
      defer { capture.close() }
      let reporter = try start(.off)
      reporter.report(.addItem, CocoaError(.fileWriteOutOfSpace))
      let turnedOn = Date()

      reporter.change(to: .on(since: turnedOn))
      let earlier = Event(level: .warning)
      earlier.timestamp = turnedOn.addingTimeInterval(-60)
      SentrySDK.capture(event: earlier)
      reporter.report(.export, CocoaError(.fileWriteOutOfSpace))

      let sent = try await capture.items(ofType: "event")
      #expect(try sent.map { try SentryReporterTests.exception($0)[0] } == ["ExportFailure"])
      #expect(try capture.sent().map(\.type) == ["event"])
    }
  }
}
