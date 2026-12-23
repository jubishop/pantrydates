// Copyright Justin Bishop, 2026

import Foundation
import GRDB
import Sentry
import Synchronization
import Testing

@testable import PantryDatesKit

#if canImport(UIKit)
import UIKit

private typealias Application = UIApplication
#else
import AppKit

private typealias Application = NSApplication
#endif

// What a Release build sends Sentry and writes to its log, read from the envelopes the real SDK
// makes. The app starts the global SDK, so these run one at a time.
@MainActor @Suite(.serialized)
struct SentryReporterTests {
  private let capture = SentryCapture()
  private let lines = Lines()
  // What someone's food might be, none of which may leave the app.
  private static let name = "Grandma's Whole Milk"
  private static let notes = "Behind the \"good\" cheese"

  private func start(
    _ variant: String = "release",
    inSimulator: Bool = false
  ) throws -> SentryReporter {
    let capture = capture
    let lines = lines
    return SentryReporter.start(
      try Self.configuration(variant),
      dsn: capture.dsn,
      inSimulator: inSimulator,
      log: FailureLog { lines.append($0) },
      configure: { capture.configure($0) }
    )
  }

  private static func configuration(_ variant: String) throws -> AppConfiguration {
    try AppConfiguration(infoDictionary: [
      "PantryDatesVariant": variant,
      "CFBundleIdentifier": "com.artisanalsoftware.pantrydates",
      "CFBundleShortVersionString": "1.0.1",
      "CFBundleVersion": "24",
      "GitCommit": "1d852446366909f8bd7bcbfa219127ff7a27a9d4",
    ])
  }

  private static func exceptions(_ item: SentryCapture.Item) throws -> [[String: Any]] {
    let exceptions = try #require(try item.json()["exception"] as? [String: Any])
    return try #require(exceptions["values"] as? [[String: Any]])
  }

  // The first exception's type and value.
  private static func exception(_ item: SentryCapture.Item) throws -> [String] {
    let first = try #require(try exceptions(item).first)
    return [try #require(first["type"] as? String), try #require(first["value"] as? String)]
  }

  // What Sentry says of the app itself, where it puts a hash of the device's ID.
  private static func appContext(_ item: SentryCapture.Item) throws -> [String: Any] {
    let contexts = try #require(try item.json()["contexts"] as? [String: Any])
    return try #require(contexts["app"] as? [String: Any])
  }

  private static func holdsFood(_ text: String) -> Bool {
    ["Grandma", "Milk", "good", "cheese"].contains { text.contains($0) }
  }

  // An error from the database that quotes the food it was saving, as GRDB's do in Debug builds.
  private static func databaseError() throws -> any Error {
    var configuration = Configuration()
    configuration.publicStatementArguments = true
    let queue = try DatabaseQueue(configuration: configuration)
    do {
      try queue.write { db in
        try db.execute(sql: "CREATE TABLE food (name TEXT UNIQUE, notes TEXT)")
        for _ in 1...2 {
          try db.execute(sql: "INSERT INTO food VALUES (?, ?)", arguments: [name, notes])
        }
      }
    } catch {
      return error
    }
    throw CocoaError(.featureUnsupported)
  }

  @Test func reportsAndLogsAFailureWithoutTheFoodItWasAbout() async throws {
    defer { capture.close() }
    let reporter = try start()
    let error = try Self.databaseError()
    #expect(Self.holdsFood("\(error)"))

    reporter.report(.saveItem, error)

    let sent = try await capture.items(ofType: "event")
    let event = try #require(sent.first)
    #expect(sent.count == 1)
    #expect(try Self.exception(event) == ["SaveItemFailure", "GRDB.DatabaseError 2067"])
    #expect(!Self.holdsFood(event.text))
    #expect(lines.written == ["SaveItemFailure: GRDB.DatabaseError 2067"])
    let json = try event.json()
    #expect(json["user"] == nil)
    #expect(json["release"] as? String == "com.artisanalsoftware.pantrydates@1.0.1+24")
    #expect(json["environment"] as? String == "production")
    let tags = json["tags"] as? [String: String]
    #expect(tags?["git-commit-hash"] == "1d852446366909f8bd7bcbfa219127ff7a27a9d4")
    #expect(try Self.appContext(event)["device_app_hash"] == nil)
  }

  // Sentry can count each time someone opens the app, in a session that names the install.
  @Test func openingTheAppSendsNothing() throws {
    defer { capture.close() }
    _ = try start()

    NotificationCenter.default.post(name: Application.didBecomeActiveNotification, object: nil)
    NotificationCenter.default.post(name: Application.willTerminateNotification, object: nil)

    #expect(try capture.sent().map(\.type) == [])
  }

  // Each failure, with each error, makes its own Sentry issue.
  @Test func groupsFailuresByWhatFailedAndItsError() async throws {
    defer { capture.close() }
    let reporter = try start()

    reporter.report(.export, CocoaError(.fileWriteOutOfSpace))
    reporter.report(.addItem, CocoaError(.fileWriteOutOfSpace))
    reporter.report(.export, CocoaError(.fileNoSuchFile))

    let events = try await capture.items(ofType: "event", count: 3)
    let fingerprints = try events.map { try #require(try $0.json()["fingerprint"] as? [String]) }
    #expect(
      Set(fingerprints) == [
        ["ExportFailure", "NSCocoaErrorDomain 640"], ["AddItemFailure", "NSCocoaErrorDomain 640"],
        ["ExportFailure", "NSCocoaErrorDomain 4"],
      ]
    )
  }

  // A crash as Sentry reports it at the next launch: its reason holds what the exception said, or
  // strings from memory, and Sentry copies its user info and Swift's last words too.
  @Test(arguments: ["nsexception", "mach", "signal", "cpp_exception"])
  func sendsACrashWithoutItsText(_ mechanismType: String) async throws {
    defer { capture.close() }
    _ = try start()
    let exception = Exception(value: "\(Self.name) > \(Self.notes)", type: "NSRangeException")
    let mechanism = Mechanism(type: mechanismType)
    mechanism.desc = Self.name
    mechanism.data = ["crash_info_messages": [Self.notes]]
    exception.mechanism = mechanism
    let event = Event(level: .fatal)
    event.exceptions = [exception]
    event.context = ["user info": ["NSException.userInfo": Self.name]]

    SentrySDK.capture(event: event)

    let sent = try #require(try await capture.items(ofType: "event").first)
    let sentException = try #require(try Self.exceptions(sent).first)
    #expect(sentException["type"] as? String == "NSRangeException")
    #expect((sentException["mechanism"] as? [String: Any])?["type"] as? String == mechanismType)
    #expect(sentException["value"] == nil)
    #expect(!Self.holdsFood(sent.text))
  }

  @Test func keepsWhatAHangMeasured() async throws {
    defer { capture.close() }
    _ = try start()
    let exception = Exception(value: "hangDuration:3.5 sec", type: "MXHangDiagnostic")
    exception.mechanism = Mechanism(type: "mx_hang_diagnostic")
    let event = Event(level: .warning)
    event.exceptions = [exception]

    SentrySDK.capture(event: event)

    let sent = try #require(try await capture.items(ofType: "event").first)
    #expect(try Self.exception(sent) == ["MXHangDiagnostic", "hangDuration:3.5 sec"])
  }

  // iOS's own report of a crash, which Sentry can attach, holds the exception's reason. A hang's
  // holds only stacks and measurements.
  @Test(arguments: [("MXCrashDiagnostic", false), ("mx_hang_diagnostic", true)])
  func attachesOnlyARawDiagnosticWithoutAReason(mechanism: String, attaches: Bool) async throws {
    defer { capture.close() }
    _ = try start()
    let exception = Exception(value: "Signal:6", type: "MetricKit")
    exception.mechanism = Mechanism(type: mechanism)
    let event = Event(level: .error)
    event.exceptions = [exception]

    SentrySDK.capture(event: event) { scope in
      scope.addAttachment(Attachment(data: Data(Self.name.utf8), filename: "DiagnosticReport.json"))
    }

    _ = try await capture.items(ofType: "event")
    let attached = try capture.sent().filter { $0.type == "attachment" }
    #expect(attached.map(\.filename) == (attaches ? ["DiagnosticReport.json"] : []))
  }

  // Sentry's breadcrumbs of screens and taps carry titles and labels, and the app's name food.
  // Feedback takes breadcrumbs too, without Sentry's last look at an event.
  @Test func sendsFeedbackAndNothingOfTheFood() async throws {
    defer { capture.close() }
    let reporter = try start()
    let screen = Breadcrumb(level: .info, category: "ui.lifecycle")
    screen.setData(value: "UIHostingController", key: "screen")
    screen.setData(value: Self.name, key: "title")
    SentrySDK.addBreadcrumb(screen)
    let tap = Breadcrumb(level: .info, category: "touch")
    tap.setData(value: "<UIButton: \(Self.name)>", key: "view")
    tap.setData(value: Self.name, key: "accessibilityIdentifier")
    SentrySDK.addBreadcrumb(tap)
    let sender = try #require(reporter.feedback)

    sender.send("Dates are hard to change")

    let feedback = try #require(try await capture.items(ofType: "feedback").first)
    let json = try feedback.json()
    let contexts = try #require(json["contexts"] as? [String: Any])
    let context = try #require(contexts["feedback"] as? [String: Any])
    #expect(context["message"] as? String == "Dates are hard to change")
    #expect(Set(context.keys) == ["message", "source"])
    #expect((json["user"] as? [String: Any] ?? [:]).isEmpty)
    #expect(try Self.appContext(feedback)["device_app_hash"] == nil)
    #expect(feedback.text.contains("UIHostingController"))
    #expect(!Self.holdsFood(feedback.text))
    #expect(try capture.sent().allSatisfy { $0.type != "attachment" })
  }

  @Test(arguments: [("dev", false), ("dev", true), ("release", true)])
  func devAndSimulatorBuildsOnlyLog(variant: String, inSimulator: Bool) throws {
    defer { capture.close() }
    let reporter = try start(variant, inSimulator: inSimulator)

    reporter.report(.launch, CocoaError(.fileWriteOutOfSpace))

    #expect(lines.written == ["LaunchFailure: NSCocoaErrorDomain 640"])
    #expect(reporter.feedback == nil)
    #expect(!SentrySDK.isEnabled)
    #expect(try capture.sent().isEmpty)
  }
}

private final class Lines: Sendable {
  private let lines = Mutex<[String]>([])

  var written: [String] { lines.withLock { $0 } }

  func append(_ line: String) {
    lines.withLock { $0.append(line) }
  }
}
