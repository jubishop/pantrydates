// Copyright Justin Bishop, 2026

import AppTelemetry
import Foundation
import Sentry

// What the app tells Sentry: crashes and hangs, which the SDK catches itself, its own failures, and
// people's feedback. Only a Release build on a device reports; Dev and the Simulator never start
// Sentry. Nothing it sends holds a food's name or notes, except what someone writes in their
// feedback, and nothing says who sent it.
public struct SentryReporter: FailureReporter {
  // The pantrydates-ios project's DSN. It is public: every Release build contains it.
  static let dsn =
    "https://d280ae3b6616bc2f71b94746b9a1a94a@o4508469263663104.ingest.us.sentry.io/4512648916697088"

  private let telemetry: Telemetry
  private let log: FailureLog

  // Starts Sentry for a build that reports. Call it once, first in launch, so Sentry can catch a
  // crash in the rest of it.
  public static func start(_ configuration: AppConfiguration) -> SentryReporter {
    #if targetEnvironment(simulator)
    start(configuration, dsn: dsn, inSimulator: true)
    #else
    start(configuration, dsn: dsn, inSimulator: false)
    #endif
  }

  static func start(
    _ configuration: AppConfiguration,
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
    let telemetry = Telemetry.start(
      TelemetryConfiguration(
        dsn: dsn,
        bundleID: configuration.bundleID,
        version: configuration.version,
        build: String(configuration.build),
        gitCommit: configuration.gitCommit,
        environment: environment
      ),
      hooks: TelemetryHooks(
        processEvent: SentryPrivacy.scrub,
        processBreadcrumb: SentryPrivacy.scrub,
        configureOptions: { options in
          // MetricKit's own report of a crash holds its reason, which can describe what is on
          // screen.
          options.enableMetricKitRawPayload = false
          configure(options)
        }
      )
    )
    return SentryReporter(telemetry: telemetry, log: log)
  }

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
