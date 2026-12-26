// Copyright Justin Bishop, 2026

import SwiftUI

// A list that can be searched, beside the details of the item picked in it. Most iPhones have room
// for only one at a time.
struct ListColumns<List: View, Details: View>: View {
  @Binding var search: String
  @ViewBuilder let list: List
  @ViewBuilder let details: Details

  var body: some View {
    // With a binding that it can change, the system hides the list as iPhone Duo folds, and sometimes
    // leaves it hidden once the phone opens, with no button that shows it.
    NavigationSplitView(columnVisibility: .constant(.all)) {
      list
        .searchable(
          text: $search,
          placement: .navigationBarDrawer(displayMode: .always),
          prompt: "Search"
        )
        .toolbar(removing: .sidebarToggle)
        // Rows in a column 320 points wide ignore swipes.
        .navigationSplitViewColumnWidth(min: 360, ideal: 400, max: 480)
    } detail: {
      details
        // Both least widths have to fit in iPhone Duo's inner display held upright, 669 points wide.
        // Otherwise the list covers the details, or a tab shows no list at all.
        .navigationSplitViewColumnWidth(min: 300, ideal: 400)
    }
    .navigationSplitViewStyle(.balanced)
  }
}
