// Copyright Justin Bishop, 2026

import Foundation

// What a UI test asks of Pantry Dates Dev at launch, through its environment. Release builds ignore
// it.
public struct TestLaunch: Equatable, Sendable {
  // `PANTRYDATES_FRESH_DATA=1`: start from an empty database, as on first launch.
  let freshData: Bool
  // `PANTRYDATES_ANIMATIONS=0`: change UIKit's views without animating them.
  public let animates: Bool
  // `PANTRYDATES_SAMPLE_ICONS=1`: suggest a made-up icon rather than ask Apple Intelligence.
  private let sampleIcons: Bool
  // `PANTRYDATES_FAKE_FEEDBACK=1`: accept feedback and send it nowhere.
  private let fakeFeedback: Bool

  public init(environment: [String: String], variant: AppConfiguration.Variant) {
    let environment = variant == .dev ? environment : [:]
    freshData = environment["PANTRYDATES_FRESH_DATA"] == "1"
    animates = environment["PANTRYDATES_ANIMATIONS"] != "0"
    sampleIcons = environment["PANTRYDATES_SAMPLE_ICONS"] == "1"
    fakeFeedback = environment["PANTRYDATES_FAKE_FEEDBACK"] == "1"
  }

  public var iconSuggester: any IconSuggester {
    sampleIcons ? SampleIconSuggester() : OnDeviceIconSuggester()
  }

  // The fake feedback sender, or the build's own, which only a build that reports has.
  public func feedback(_ sender: (any FeedbackSender)?) -> (any FeedbackSender)? {
    fakeFeedback ? FakeFeedbackSender() : sender
  }

  // Opens the app's database in `directory`, emptying it first for fresh data.
  public func openDatabase(in directory: URL) throws -> AppDatabase {
    if freshData, FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)) {
      try FileManager.default.removeItem(at: directory)
    }
    return try AppDatabase(directory: directory)
  }
}
