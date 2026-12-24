// Copyright Justin Bishop, 2026

import ClipArt
import CryptoKit
import Foundation
import FoundationModels

// The shared clip art set, limited to what expires, and the matching that finds a food's drawing in
// it from the food's name.
public struct Drawings: Sendable {
  // What the matching says about a name.
  enum Answer: Equatable, Sendable {
    case drawing(ClipArtCatalog.Drawing)
    // No drawing shows it.
    case noMatch
    // Only the model could say, and this device doesn't have it now, or ever.
    case modelUnavailable
  }

  public let catalog: ClipArtCatalog
  // Names this set of drawings. A release with more or better-matched drawings has another.
  let catalogID: String
  private let model: any ArtModel

  public init(contentsOf catalog: URL, model: any ArtModel) throws {
    self.catalog = try ClipArtCatalog(contentsOf: catalog).expiring
    catalogID = SHA256.hash(data: try Data(contentsOf: catalog)).prefix(8)
      .map { byte in (byte < 16 ? "0" : "") + String(byte, radix: 16) }.joined()
    self.model = model
  }

  // The drawing with this key, or the grocery bag for nil.
  public func drawing(_ key: String?) -> ClipArtCatalog.Drawing {
    guard let key else { return catalog.fallback }
    return catalog.drawing(key)
  }

  // The drawing whose name or synonym is this food's name, which asks the model nothing.
  func listed(_ name: String) -> ClipArtCatalog.Drawing? { catalog.named(name) }

  // The drawing for a food's name: one that lists the name, or else the model's choice.
  func answer(for name: String) async throws -> Answer {
    if let listed = listed(name) { return .drawing(listed) }
    guard model.isAvailable else { return .modelUnavailable }
    let picks = try await ArtPicker(catalog: catalog, model: model).picks(for: name)
    guard let match = picks.match else { return .noMatch }
    return .drawing(match)
  }

  // The few drawings closest to a food's name, best first. Without the model, or once it has had too
  // many requests, what the name ends in comes first when the set lists it, such as granola for
  // peanut butter granola, then those whose names and synonyms share the most words with it.
  func closest(to name: String) async throws -> [ClipArtCatalog.Drawing] {
    if model.isAvailable {
      do {
        return try await closest(to: name, by: model)
      } catch LanguageModelError.rateLimited {
        // The words alone still find some.
      }
    }
    return try await closest(to: name, by: SilentArtModel())
  }

  private func closest(
    to name: String,
    by model: any ArtModel
  ) async throws -> [ClipArtCatalog.Drawing] {
    try await ArtPicker(catalog: catalog, model: model).picks(for: name).closest
  }

  func pick(_ drawing: ClipArtCatalog.Drawing?) -> DrawingPick {
    DrawingPick(key: drawing?.key, catalog: catalogID)
  }
}

// Knows no product, agrees that a food is what its name ends in, and chooses no other drawing,
// which leaves the matching to the words alone.
private struct SilentArtModel: ArtModel {
  var isAvailable: Bool { true }

  func product(named name: String) async throws -> String? { nil }

  func choice(
    for name: String,
    product: String?,
    among candidates: [ClipArtCatalog.Drawing]
  ) async throws -> ClipArtCatalog.Drawing? { nil }
}

// A made-up model for UI tests, which can't count on Apple Intelligence: it knows one brand,
// agrees that a food is what its name ends in, and finds no drawing for anything else the set
// doesn't list.
struct SampleArtModel: ArtModel {
  static let brand = "Sample Cola"

  var isAvailable: Bool { true }

  func product(named name: String) async throws -> String? { name == Self.brand ? "soda" : nil }

  func choice(
    for name: String,
    product: String?,
    among candidates: [ClipArtCatalog.Drawing]
  ) async throws -> ClipArtCatalog.Drawing? { nil }
}
