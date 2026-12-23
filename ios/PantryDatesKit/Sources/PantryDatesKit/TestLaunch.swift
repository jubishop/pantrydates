// Copyright Justin Bishop, 2026

import ClipArt
import Foundation

// What a UI test asks of Pantry Dates Dev at launch, through its environment. Release builds ignore
// it.
public struct TestLaunch: Equatable, Sendable {
  // The database to start from.
  enum StartingData: Equatable, Sendable {
    // The one from the last launch.
    case kept
    // `PANTRYDATES_DATA=fresh`: none, as on first launch.
    case fresh
    // `PANTRYDATES_DATA=version-1`: one that version 1.0 left, with made-up food.
    case version1
    // `PANTRYDATES_DATA=broken-version-1`: the same with a date that can't be read, whose update
    // fails.
    case brokenVersion1
  }

  let data: StartingData
  // `PANTRYDATES_ANIMATIONS=0`: change UIKit's views without animating them.
  public let animates: Bool
  // `PANTRYDATES_SAMPLE_DRAWINGS=1`: match drawings with a made-up model rather than ask Apple
  // Intelligence.
  private let sampleDrawings: Bool
  // `PANTRYDATES_FAKE_FEEDBACK=1`: accept feedback and send it nowhere.
  private let fakeFeedback: Bool

  public init(environment: [String: String], variant: AppConfiguration.Variant) {
    let environment = variant == .dev ? environment : [:]
    data =
      switch environment["PANTRYDATES_DATA"] {
      case "fresh": .fresh
      case "version-1": .version1
      case "broken-version-1": .brokenVersion1
      default: .kept
      }
    animates = environment["PANTRYDATES_ANIMATIONS"] != "0"
    sampleDrawings = environment["PANTRYDATES_SAMPLE_DRAWINGS"] == "1"
    fakeFeedback = environment["PANTRYDATES_FAKE_FEEDBACK"] == "1"
  }

  public var artModel: any ArtModel { sampleDrawings ? SampleArtModel() : OnDeviceArtModel() }

  // The fake feedback sender, or the build's own, which only a build that reports has.
  public func feedback(_ sender: (any FeedbackSender)?) -> (any FeedbackSender)? {
    fakeFeedback ? FakeFeedbackSender() : sender
  }

  // Turns problem reports back on, unless the test keeps the last launch's data.
  public func prepareReportChoice(at file: URL) throws {
    guard data != .kept else { return }
    try FileManager.default.removeItemIfPresent(at: file)
  }

  // Puts the database to start from in `directory`, before the app opens it.
  public func prepareDatabase(in directory: URL) throws {
    guard data != .kept else { return }
    try FileManager.default.removeItemIfPresent(at: directory)
    switch data {
    case .kept, .fresh: break
    case .version1: try SampleVersion1.write(to: directory)
    case .brokenVersion1: try SampleVersion1.write(to: directory, breaksADate: true)
    }
  }
}
