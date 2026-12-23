// Copyright Justin Bishop, 2026

import Foundation
import PantryDatesKit
import Testing

struct AppConfigurationTests {
  private static func info(_ changes: [String: Any] = [:]) -> [String: Any] {
    [
      "PantryDatesVariant": "release",
      "CFBundleIdentifier": "com.artisanalsoftware.pantrydates",
      "CFBundleShortVersionString": "1.0.1",
      "CFBundleVersion": "42",
      "GitCommit": "1d852446366909f8bd7bcbfa219127ff7a27a9d4",
    ]
    .merging(changes) { $1 }
  }

  @Test func readsTheBuildsSettings() throws {
    let configuration = try AppConfiguration(infoDictionary: Self.info())
    #expect(configuration.variant == .release)
    #expect(configuration.bundleID == "com.artisanalsoftware.pantrydates")
    #expect(configuration.version == "1.0.1")
    #expect(configuration.build == 42)
    #expect(configuration.gitCommit == "1d852446366909f8bd7bcbfa219127ff7a27a9d4")
    let dev = try AppConfiguration(infoDictionary: Self.info(["PantryDatesVariant": "dev"]))
    #expect(dev.variant == .dev)
  }

  @Test(
    arguments: [
      "PantryDatesVariant", "CFBundleIdentifier", "CFBundleShortVersionString", "CFBundleVersion",
      "GitCommit",
    ]
  )
  func needsEachSetting(_ key: String) {
    var info = Self.info()
    info.removeValue(forKey: key)
    #expect(throws: AppConfiguration.Failure.missingValue(key: key)) {
      try AppConfiguration(infoDictionary: info)
    }
  }

  @Test(
    arguments: [
      ("PantryDatesVariant", "beta"), ("CFBundleIdentifier", ""),
      ("CFBundleShortVersionString", ""), ("CFBundleShortVersionString", "1.0 beta"),
      ("CFBundleVersion", "0"), ("CFBundleVersion", "-1"), ("CFBundleVersion", "1.5"),
      ("CFBundleVersion", "1234567890123456"), ("GitCommit", ""), ("GitCommit", "1d85244"),
      ("GitCommit", "1D852446366909F8BD7BCBFA219127FF7A27A9D4"),
    ]
  )
  func rejectsAnInvalidSetting(key: String, value: String) {
    #expect(throws: AppConfiguration.Failure.invalidValue(key: key)) {
      try AppConfiguration(infoDictionary: Self.info([key: value]))
    }
  }
}
