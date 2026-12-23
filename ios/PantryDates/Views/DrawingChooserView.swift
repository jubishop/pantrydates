// Copyright Justin Bishop, 2026

import ClipArt
import PantryDatesKit
import SwiftUI

// The screen that chooses a food's drawing: the closest few to its name, then every drawing by
// category, which a search narrows by name, synonym, and category.
struct DrawingChooserView: View {
  @Bindable var model: DrawingChooserModel
  @ScaledMetric(relativeTo: .caption) private var cellWidth = 96.0

  var body: some View {
    Group {
      if model.categories.isEmpty {
        MessageView(
          title: "No Results",
          systemImage: "magnifyingglass",
          text: "No drawing goes by that name. Try a plainer one, such as bread."
        )
      } else {
        drawings
      }
    }
    .navigationTitle("Drawings")
    .navigationBarTitleDisplayMode(.inline)
    .searchable(
      text: $model.search,
      placement: .navigationBarDrawer(displayMode: .always),
      prompt: "Search"
    )
    .autocorrectionDisabled()
    .task { await model.findClosest() }
  }

  private var drawings: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 24) {
        if model.search.isEmpty, !model.closest.isEmpty {
          section("Closest", model.closest)
        }
        ForEach(model.categories) { category in
          section(category.name, category.drawings)
        }
      }
      .padding()
    }
  }

  private func section(_ title: String, _ drawings: [ClipArtCatalog.Drawing]) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(title)
        .font(.headline)
        .accessibilityAddTraits(.isHeader)
      LazyVGrid(
        columns: [GridItem(.adaptive(minimum: cellWidth), spacing: 8, alignment: .top)],
        spacing: 12
      ) {
        ForEach(drawings) { drawing in
          Button {
            endEditing()
            model.choose(drawing)
          } label: {
            cell(drawing)
          }
          .buttonStyle(.plain)
          .accessibilityAddTraits(drawing.key == model.chosen ? .isSelected : [])
        }
      }
    }
  }

  private func cell(_ drawing: ClipArtCatalog.Drawing) -> some View {
    VStack(spacing: 4) {
      DrawingView(drawing: drawing, side: 64)
      Text(drawing.name)
        .font(.caption)
        .multilineTextAlignment(.center)
    }
    .padding(8)
    .frame(maxWidth: .infinity)
    .overlay {
      // An outline, since a fill behind the drawings leaves some short of the contrast audit.
      if drawing.key == model.chosen {
        RoundedRectangle(cornerRadius: 12)
          .strokeBorder(.tint, lineWidth: 2)
      }
    }
    .contentShape(.rect)
  }
}
