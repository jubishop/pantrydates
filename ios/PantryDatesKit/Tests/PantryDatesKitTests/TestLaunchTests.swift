// Copyright Justin Bishop, 2026

import AppTelemetry
import ClipArt
import Foundation
import GRDB
import Testing

@testable import PantryDatesKit

struct TestLaunchTests {
  private let environment = [
    "PANTRYDATES_DATA": "fresh", "PANTRYDATES_ANIMATIONS": "0", "PANTRYDATES_SAMPLE_DRAWINGS": "1",
    "PANTRYDATES_FAKE_FEEDBACK": "1",
  ]

  @Test func devReadsTheEnvironment() {
    let launch = TestLaunch(environment: environment, variant: .dev)
    #expect(launch.data == .fresh)
    #expect(!launch.animates)
    #expect(launch.artModel is SampleArtModel)
    #expect(launch.feedback(nil) is FakeFeedbackSender)
  }

  @Test func devRunsAsUsualWithoutIt() {
    let launch = TestLaunch(environment: [:], variant: .dev)
    #expect(launch.data == .kept)
    #expect(launch.animates)
    #expect(launch.artModel is OnDeviceArtModel)
    #expect(launch.feedback(nil) == nil)
  }

  @Test func releaseIgnoresIt() {
    let launch = TestLaunch(environment: environment, variant: .release)
    #expect(launch == TestLaunch(environment: [:], variant: .release))
    #expect(launch.data == .kept)
  }

  // A UI test starts with reports on, unless it keeps the last launch's data.
  @Test func turnsReportsBackOnWithFreshData() throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "report-choice.json")
      let file = ReportChoiceFile(url: url)
      try file.write(.off)

      try TestLaunch(environment: [:], variant: .dev).prepareReportChoice(at: url)
      #expect(file.read() == .off)
      try TestLaunch(environment: environment, variant: .release).prepareReportChoice(at: url)
      #expect(file.read() == .off)
      try TestLaunch(environment: environment, variant: .dev).prepareReportChoice(at: url)
      #expect(file.read() == .on(since: nil))
    }
  }

  private func open(_ data: String?, in directory: URL) throws -> AppDatabase {
    let environment = data == nil ? [:] : ["PANTRYDATES_DATA": data ?? ""]
    try TestLaunch(environment: environment, variant: .dev).prepareDatabase(in: directory)
    return try AppDatabase(directory: directory)
  }

  @Test func startsFromTheDataItNames() throws {
    try withTemporaryDirectory { directory in
      let count = { (database: AppDatabase) in
        try database.writer.read { try AppDatabase.currentItems($0).count }
      }
      let old = try open("version-1", in: directory)
      #expect(try count(old) == 4)
      #expect(try old.writer.read(AppDatabase.finishedItems).count == 3)
      #expect(try count(open(nil, in: directory)) == 4)
      #expect(try count(open("fresh", in: directory)) == 0)
      #expect(throws: DatabaseUpdate.Failure.self) {
        try open("broken-version-1", in: directory)
      }
    }
  }
}

@MainActor
struct LaunchModelTests {
  // A failed update says so and leaves the food alone, and another try can open it.
  @Test func explainsAnUpdateThatFailedAndTriesAgain() throws {
    try withTemporaryDirectory { directory in
      try SampleVersion1.write(to: directory, breaksADate: true)
      let reporter = RecordingReporter()
      let launch = LaunchModel(drawings: try sampleDrawings(), reporter: reporter) {
        try AppDatabase(directory: directory)
      }

      guard case .failed(let problem) = launch.state else {
        Issue.record("It opened")
        return
      }
      #expect(problem.title == "Your Food Couldn't Be Updated")
      #expect(problem.explanation.contains("Nothing was changed or lost."))
      #expect(!problem.detail.contains("someday"))
      #expect(reporter.reported == [.updateDatabase])

      try FileManager.default.removeItem(at: directory)
      try SampleVersion1.write(to: directory)
      launch.tryAgain()
      guard case .ready(let services) = launch.state else {
        Issue.record("It didn't open")
        return
      }
      #expect(try services.database.writer.read(AppDatabase.currentItems).count == 4)
    }
  }

  // Once the app is active, it draws the food it moved and lets go of what an old update left.
  @Test func worksInTheBackgroundWhileActive() async throws {
    let directory = URL.temporaryDirectory.appending(path: "PantryDates-\(UUID().uuidString)")
    defer { remove(directory) }
    try SampleVersion1.write(to: directory)
    let launch = LaunchModel(drawings: try sampleDrawings(), reporter: RecordingReporter()) {
      try AppDatabase(directory: directory, now: Date(timeIntervalSinceNow: -31 * 86_400))
    }
    guard case .ready(let services) = launch.state else {
      Issue.record("It didn't open")
      return
    }
    let files = {
      try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false))
    }
    #expect(try files().count == 2)

    launch.setActive(false)
    #expect(launch.illustrator?.work == nil)
    launch.setActive(true)
    await launch.illustrator?.work?.value

    #expect(try files() == ["db.sqlite"])
    let foods = try services.database.knownFoods().map(\.food)
    #expect(foods.count == 6)
    #expect(foods.first { $0.name == "Rice" }?.drawing == "rice")
  }

  @Test func explainsADatabaseThatWillNotOpen() throws {
    try withTemporaryDirectory { directory in
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      let file = directory.appending(path: "db.sqlite")
      try Data(repeating: 7, count: 4096).write(to: file)
      let reporter = RecordingReporter()

      let launch = LaunchModel(drawings: try sampleDrawings(), reporter: reporter) {
        try AppDatabase(directory: directory)
      }

      guard case .failed(let problem) = launch.state else {
        Issue.record("It opened")
        return
      }
      #expect(problem.title == "Your Food Couldn't Be Opened")
      #expect(problem.detail == "GRDB.DatabaseError 26")
      #expect(reporter.reported == [.launch])
      #expect(try Data(contentsOf: file) == Data(repeating: 7, count: 4096))
    }
  }
}
