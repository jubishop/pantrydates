// Copyright Justin Bishop, 2026

import ClipArt
import Observation

// The screen that chooses a food's drawing: the few closest to its name, then every drawing by
// category, which a search narrows by name, synonym, and category. Each opening is its own screen, so
// it is equal only to itself.
@MainActor
@Observable
public final class DrawingChooserModel: Identifiable, Hashable {
  public var search = ""
  // The closest drawings, best first, once the matching has them.
  public private(set) var closest: [ClipArtCatalog.Drawing] = []
  // The key of the drawing the food has now.
  public let chosen: String
  private let name: String
  private let services: Services
  private let onChoose: @MainActor (ClipArtCatalog.Drawing) -> Void

  init(
    name: String,
    chosen: String,
    services: Services,
    onChoose: @escaping @MainActor (ClipArtCatalog.Drawing) -> Void
  ) {
    self.name = FoodName.trimmed(name)
    self.chosen = chosen
    self.services = services
    self.onChoose = onChoose
  }

  // The drawings the search finds, by category.
  public var categories: [ClipArtCatalog.Category] { services.drawings.catalog.search(search) }

  // Finds the closest drawings. The whole set shows meanwhile, and when that fails.
  public func findClosest() async {
    guard closest.isEmpty, !name.isEmpty else { return }
    do {
      closest = try await services.drawings.closest(to: name)
    } catch {
      guard !Task.isCancelled else { return }
      services.reporter.report(.pickDrawing, error)
    }
  }

  public func choose(_ drawing: ClipArtCatalog.Drawing) {
    onChoose(drawing)
  }

  nonisolated public static func == (lhs: DrawingChooserModel, rhs: DrawingChooserModel) -> Bool {
    lhs === rhs
  }

  nonisolated public func hash(into hasher: inout Hasher) {
    hasher.combine(ObjectIdentifier(self))
  }
}
