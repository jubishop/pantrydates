// Copyright Justin Bishop, 2026

import AppTelemetry
import Foundation
import Observation

// The switch that turns the app's problem reports off and on.
@MainActor
@Observable
public final class ProblemReportsModel {
  // What went wrong with the last change, until the person has read it.
  public var problem: String?
  private var choice: ReportChoice
  private let file: ReportChoiceFile
  private let reporter: SentryReporter

  // `choice` is what `reporter` started with.
  public init(choice: ReportChoice, file: ReportChoiceFile, reporter: SentryReporter) {
    self.choice = choice
    self.file = file
    self.reporter = reporter
  }

  public var isOn: Bool {
    get { choice != .off }
    set {
      guard newValue != isOn else { return }
      change(to: newValue ? .on(since: Date()) : .off)
    }
  }

  // The choice takes effect even when it can't be saved, and then lasts for this run.
  private func change(to choice: ReportChoice) {
    let saving = Result { try file.write(choice) }
    self.choice = choice
    reporter.change(to: choice)
    guard case .failure(let error) = saving else { return }
    reporter.report(.saveReportChoice, error)
    problem =
      "Your choice couldn't be saved, so it lasts only until Pantry Dates next opens. Check "
      + "that there is free space, then try again."
  }
}
