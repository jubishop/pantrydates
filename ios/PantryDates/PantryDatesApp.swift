// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

@main
struct PantryDatesApp: App {
  @State private var launch: LaunchModel
  @State private var problemReports: ProblemReportsModel
  @Environment(\.scenePhase) private var scenePhase
  private let feedbackSender: (any FeedbackSender)?

  init() {
    let configuration: AppConfiguration
    do {
      configuration = try AppConfiguration(infoDictionary: Bundle.main.infoDictionary ?? [:])
    } catch {
      fatalError("The build's Pantry Dates settings are invalid: \(error)")
    }
    let test = TestLaunch(
      environment: ProcessInfo.processInfo.environment,
      variant: configuration.variant
    )
    // Sentry starts as soon as the app knows what it may send, so it can catch a crash in the rest of
    // launch.
    let choices = URL.applicationSupportDirectory.appending(path: "report-choice.json")
    do {
      try test.prepareReportChoice(at: choices)
    } catch {
      fatalError("The last test's choice couldn't be deleted: \(error)")
    }
    let choiceFile = ReportChoiceFile(url: choices)
    let choice = choiceFile.read()
    let reporter = SentryReporter.start(configuration, choice: choice)
    _problemReports = State(
      initialValue: ProblemReportsModel(choice: choice, file: choiceFile, reporter: reporter)
    )
    if !test.animates { UIView.turnAnimationsOff() }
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
        .environment(problemReports)
    }
    .onChange(of: scenePhase, initial: true) { _, phase in launch.setActive(phase == .active) }
  }
}
