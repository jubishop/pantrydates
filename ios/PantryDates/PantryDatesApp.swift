// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

@main
struct PantryDatesApp: App {
  @State private var launch: LaunchModel
  @Environment(\.scenePhase) private var scenePhase
  private let feedbackSender: (any FeedbackSender)?

  init() {
    let configuration: AppConfiguration
    do {
      configuration = try AppConfiguration(infoDictionary: Bundle.main.infoDictionary ?? [:])
    } catch {
      fatalError("The build's Pantry Dates settings are invalid: \(error)")
    }
    // Sentry starts first, so it can catch a crash in the rest of launch.
    let reporter = SentryReporter.start(configuration)
    let test = TestLaunch(
      environment: ProcessInfo.processInfo.environment,
      variant: configuration.variant
    )
    if !test.animates { UIView.setAnimationsEnabled(false) }
    feedbackSender = test.feedback(reporter.feedback)
    let drawings: Drawings
    do {
      drawings = try Drawings(
        contentsOf: Bundle.clipArt.bundleURL.appending(path: "catalog.json"),
        model: test.artModel
      )
    } catch {
      fatalError("The build's clip art catalog is invalid")
    }
    let folder = URL.applicationSupportDirectory.appending(path: "Database")
    do {
      try test.prepareDatabase(in: folder)
    } catch {
      fatalError("A test's data couldn't be written: \(error)")
    }
    _launch = State(
      initialValue: LaunchModel(drawings: drawings, reporter: reporter) {
        try AppDatabase(directory: folder)
      }
    )
  }

  var body: some Scene {
    WindowGroup {
      RootView(launch: launch)
        .environment(\.feedbackSender, feedbackSender)
    }
    .onChange(of: scenePhase, initial: true) { _, phase in launch.setActive(phase == .active) }
  }
}
