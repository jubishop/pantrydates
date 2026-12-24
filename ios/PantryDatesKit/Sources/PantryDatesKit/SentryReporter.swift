// Copyright Justin Bishop, 2026

import AppTelemetry
import Foundation
import Sentry
import Synchronization

// What the app tells Sentry: crashes and hangs, which the SDK catches itself, its own failures, and
// people's feedback. Only a Release build on a device reports; Dev and the Simulator never start
// Sentry. Nothing it sends holds a food's name or notes, except what someone writes in their
// feedback, and nothing says who sent it. With reports turned off, only feedback goes.
public final class SentryReporter: FailureReporter {
  // One start of the SDK, which each change of the choice ends.
  private struct Run: Sendable {
    let telemetry: Telemetry
    let uploads: UploadGate
  }

  // The pantrydates-ios project's DSN. It is public: every Release build contains it.
  static let dsn =
    "https://d280ae3b6616bc2f71b94746b9a1a94a@o4508469263663104.ingest.us.sentry.io/4512648916697088"

  private let log: FailureLog
  private let start: @Sendable (ReportChoice) -> Run
  private let run: Mutex<Run>

  // Starts Sentry for a build that reports. Call it once, as early in launch as the choice is known,
  // so Sentry can catch a crash in the rest of it.
  public static func start(
    _ configuration: AppConfiguration,
    choice: ReportChoice
  ) -> SentryReporter {
    #if targetEnvironment(simulator)
    start(configuration, choice: choice, dsn: dsn, inSimulator: true)
    #else
    start(configuration, choice: choice, dsn: dsn, inSimulator: false)
    #endif
  }

  static func start(
    _ configuration: AppConfiguration,
    choice: ReportChoice = .on(since: nil),
    dsn: String,
    inSimulator: Bool,
    log: FailureLog = FailureLog(),
    configure: @escaping @Sendable (Options) -> Void = { _ in }
  ) -> SentryReporter {
    let environment: TelemetryEnvironment =
      switch configuration.variant {
      case .release where !inSimulator: .release("production")
      case .release, .dev: .development
      }
    let telemetry = TelemetryConfiguration(
      dsn: dsn,
      bundleID: configuration.bundleID,
      version: configuration.version,
      build: String(configuration.build),
      gitCommit: configuration.gitCommit,
      environment: environment,
      crashText: .drop
    )
    return SentryReporter(choice: choice, log: log) { choice in
      let uploads = UploadGate()
      let hooks = TelemetryHooks(
        processEvent: { SentryPrivacy.sends($0, choice) ? $0 : nil },
        processBreadcrumb: { choice == .off ? nil : SentryPrivacy.scrub($0) },
        configureOptions: { options in
          options.urlSession = uploads.session()
          configure(options)
          guard choice == .off else { return }
          SentryPrivacy.keepOnlyFeedback(options)
          // The SDK sends what waits as it starts, so the reports go first. If one can't be deleted,
          // nothing goes until a later launch deletes it.
          do {
            try SentryFiles(folder: URL(filePath: options.cacheDirectoryPath)).deleteReports()
          } catch {
            log.report(.deleteReports, error)
            uploads.close()
          }
        }
      )
      return Run(telemetry: Telemetry.start(telemetry, hooks: hooks), uploads: uploads)
    }
  }

  private init(
    choice: ReportChoice,
    log: FailureLog,
    start: @escaping @Sendable (ReportChoice) -> Run
  ) {
    self.log = log
    self.start = start
    run = Mutex(start(choice))
  }

  // Starts Sentry again with the new choice, which takes effect at once.
  @MainActor func change(to choice: ReportChoice) {
    let current = run.withLock { $0 }
    guard current.telemetry.isReporting else { return }
    // Sentry would send what waits as it closes, so its uploads end first.
    current.uploads.close()
    SentrySDK.close()
    let next = start(choice)
    run.withLock { $0 = next }
  }

  private var telemetry: Telemetry { run.withLock { $0.telemetry } }

  // Sends the Send Feedback form's reports, or nil in a build that doesn't report.
  public var feedback: (any FeedbackSender)? {
    telemetry.isReporting ? SentryFeedbackSender(telemetry: telemetry) : nil
  }

  // Logs the failure and sends it as an error event, which Sentry groups into one issue per
  // failure and error.
  public func report(_ failure: AppFailure, _ error: any Error) {
    log.report(failure, error)
    guard telemetry.isReporting else { return }
    let detail = AppFailure.detail(error)
    let event = Event(level: .error)
    event.exceptions = [Exception(value: detail, type: failure.rawValue)]
    event.fingerprint = [failure.rawValue, detail]
    SentrySDK.capture(event: event)
  }
}

// Sends feedback as Sentry user feedback. Sentry keeps a report made offline until the device is
// back online.
private struct SentryFeedbackSender: FeedbackSender {
  let telemetry: Telemetry

  func send(_ message: String) {
    telemetry.sendFeedback(message)
  }
}
