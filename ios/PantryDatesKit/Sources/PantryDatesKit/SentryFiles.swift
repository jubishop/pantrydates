// Copyright Justin Bishop, 2026

import Foundation

// What Sentry keeps on the device. The files are its own, so an update can move them, which the
// tests would show.
struct SentryFiles {
  // Sentry's `cacheDirectoryPath`.
  let folder: URL

  // Deletes each report that waits to be sent, and what Sentry gathered for the next one, but not
  // the feedback that waits with them. The random ID Sentry keeps for the install stays, since the
  // SDK remembers it, and AppTelemetry reads its file to keep the ID out of reports.
  func deleteReports() throws {
    try FileManager.default.removeItemIfPresent(at: folder.appending(path: "SentryCrash"))
    for project in try contents(of: folder.appending(path: "io.sentry")) {
      for item in try contents(of: project) {
        if item.lastPathComponent == "envelopes" {
          for envelope in try contents(of: item) { try keepFeedback(in: envelope) }
        } else {
          try FileManager.default.removeItemIfPresent(at: item)
        }
      }
    }
  }

  private func contents(of directory: URL) throws -> [URL] {
    guard FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)) else {
      return []
    }
    return try FileManager.default.contentsOfDirectory(
      at: directory,
      includingPropertiesForKeys: nil
    )
  }

  private func keepFeedback(in file: URL) throws {
    let envelope: Data
    do {
      envelope = try Data(contentsOf: file)
    } catch CocoaError.fileReadNoSuchFile {
      // Sentry can still be deleting one it sent just before it closed.
      return
    }
    guard let feedback = Self.feedback(in: envelope) else {
      try FileManager.default.removeItemIfPresent(at: file)
      return
    }
    if feedback != envelope { try feedback.write(to: file, options: .atomic) }
  }

  // An envelope with only its feedback, or nil when it has none. Sentry adds its counts of dropped
  // reports to whatever goes next. An envelope is a header line, then items, each a header line and
  // a payload of the length that line gives.
  static func feedback(in envelope: Data) -> Data? {
    struct Header: Decodable {
      let type: String
      let length: Int
    }
    let newline = UInt8(ascii: "\n")
    guard let end = envelope.firstIndex(of: newline) else { return nil }
    var kept = envelope[...end]
    var rest = envelope[(end + 1)...]
    var hasFeedback = false
    while let end = rest.firstIndex(of: newline) {
      let header: Header
      do {
        header = try JSONDecoder().decode(Header.self, from: rest[..<end])
      } catch {
        // Sentry drops an envelope it can't read, too.
        return nil
      }
      let payload = rest[(end + 1)...]
      guard (0...payload.count).contains(header.length) else { return nil }
      let next = payload.startIndex + header.length
      if header.type == "feedback" {
        kept += rest[..<next] + [newline]
        hasFeedback = true
      }
      rest = rest[next...].drop { $0 == newline }
    }
    return hasFeedback ? kept : nil
  }
}
