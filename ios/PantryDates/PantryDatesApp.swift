// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

@main
struct PantryDatesApp: App {
  private let launch: Launch
  private let reporter: SentryReporter
  private let iconSuggester: any IconSuggester
  private let feedbackSender: (any FeedbackSender)?

  init() {
    let configuration: AppConfiguration
    do {
      configuration = try AppConfiguration(infoDictionary: Bundle.main.infoDictionary ?? [:])
    } catch {
      fatalError("The build's Pantry Dates settings are invalid: \(error)")
    }
    // Sentry starts first, so it can catch a crash in the rest of launch.
    reporter = SentryReporter.start(configuration)
    let test = TestLaunch(
      environment: ProcessInfo.processInfo.environment,
      variant: configuration.variant
    )
    if !test.animates { UIView.setAnimationsEnabled(false) }
    iconSuggester = test.iconSuggester
    feedbackSender = test.feedback(reporter.feedback)
    do {
      launch = .ready(
        try test.openDatabase(in: URL.applicationSupportDirectory.appending(path: "Database"))
      )
    } catch {
      reporter.report(.launch, error)
      launch = .failed(error.localizedDescription)
    }
  }

  var body: some Scene {
    WindowGroup {
      RootView(launch: launch)
        .environment(\.failureReporter, reporter)
        .environment(\.iconSuggester, iconSuggester)
        .environment(\.feedbackSender, feedbackSender)
    }
  }
}

// What the app has to show once it starts: its database, or why that didn't open.
enum Launch {
  case ready(AppDatabase)
  case failed(String)
}
