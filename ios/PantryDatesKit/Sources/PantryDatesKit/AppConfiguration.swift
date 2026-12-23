// Copyright Justin Bishop, 2026

import Foundation

// The variant's build settings, which the app's Info.plist carries from its .xcconfig files.
public struct AppConfiguration: Equatable, Sendable {
  public enum Variant: String, Equatable, Sendable, CaseIterable {
    case dev
    case release
  }

  public enum Failure: Error, Equatable {
    case missingValue(key: String)
    case invalidValue(key: String)
  }

  public let variant: Variant
  public let bundleID: String
  // The marketing version, such as `1.0`, and the build number.
  public let version: String
  public let build: Int
  // The full SHA of the commit the build came from.
  public let gitCommit: String

  public init(infoDictionary: [String: Any]) throws(Failure) {
    variant = try Self.value(for: "PantryDatesVariant", in: infoDictionary) {
      Variant(rawValue: $0)
    }
    bundleID = try Self.value(for: "CFBundleIdentifier", in: infoDictionary) { text in
      text.isEmpty ? nil : text
    }
    version = try Self.value(for: "CFBundleShortVersionString", in: infoDictionary) { text in
      Self.matches(text, allowed: Self.digits + ".") ? text : nil
    }
    build = try Self.value(for: "CFBundleVersion", in: infoDictionary) { text in
      guard text.count <= 15, Self.matches(text, allowed: Self.digits), let number = Int(text),
        number > 0
      else { return nil }
      return number
    }
    gitCommit = try Self.value(for: "GitCommit", in: infoDictionary) { text in
      text.count == 40 && Self.matches(text, allowed: Self.digits + "abcdef") ? text : nil
    }
  }

  private static let digits = "0123456789"

  private static func matches(_ text: String, allowed: String) -> Bool {
    !text.isEmpty && text.allSatisfy { allowed.contains($0) }
  }

  private static func value<Value>(
    for key: String,
    in infoDictionary: [String: Any],
    parse: (String) -> Value?
  ) throws(Failure) -> Value {
    guard let text = infoDictionary[key] as? String else { throw .missingValue(key: key) }
    guard let value = parse(text) else { throw .invalidValue(key: key) }
    return value
  }
}
