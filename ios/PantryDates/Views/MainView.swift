// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// The current and finished food, each in a tab.
struct MainView: View {
  private enum List { case current, finished }

  let services: Services
  @State private var list = List.current

  var body: some View {
    TabView(selection: $list) {
      Tab("Food", systemImage: "refrigerator", value: .current) {
        CurrentItemsView(services: services)
      }
      Tab("Finished", systemImage: "checkmark.circle", value: .finished) {
        FinishedItemsView(services: services)
      }
    }
    .task {
      // In iOS 27, a split view in a tab first opened later leaves an empty strip under an iPad's tab
      // bar. Opening it at launch doesn't.
      guard UIDevice.current.userInterfaceIdiom == .pad else { return }
      list = .finished
      await Task.yield()
      list = .current
    }
  }
}
