// Copyright Justin Bishop, 2026

import SwiftUI

// A list that can be searched, beside the details of the item picked in it. An iPhone shows one at a
// time.
struct ListColumns<List: View, Details: View>: View {
  @Binding var search: String
  @ViewBuilder let list: List
  @ViewBuilder let details: Details
  @State private var columns = NavigationSplitViewVisibility.all

  var body: some View {
    NavigationSplitView(columnVisibility: $columns) {
      list
        .searchable(
          text: $search,
          placement: .navigationBarDrawer(displayMode: .always),
          prompt: "Search"
        )
        .toolbar(removing: .sidebarToggle)
        .navigationSplitViewColumnWidth(min: 360, ideal: 400, max: 480)
    } detail: {
      details
        // Without a width of their own, the details leave too little room on an iPad mini in portrait:
        // the list covers them, or is so narrow that its rows ignore swipes.
        .navigationSplitViewColumnWidth(min: 320, ideal: 400)
    }
    .navigationSplitViewStyle(.balanced)
  }
}
