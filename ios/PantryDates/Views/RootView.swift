// Copyright Justin Bishop, 2026

import SwiftUI

struct RootView: View {
  let launch: Launch

  var body: some View {
    switch launch {
    case .ready(let database):
      ContentView(database: database)
    case .failed(let reason):
      ContentUnavailableView(
        "Pantry Dates Couldn't Open Its Food",
        systemImage: "exclamationmark.triangle",
        description: Text(reason)
      )
    }
  }
}
