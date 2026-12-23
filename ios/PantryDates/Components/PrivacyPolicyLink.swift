// Copyright Justin Bishop, 2026

import SwiftUI

// Opens the privacy policy in the browser. App Store Connect gives the same address.
struct PrivacyPolicyLink: View {
  private static let policy: URL = {
    let address = "https://github.com/jubishop/pantrydates/blob/main/PRIVACY.md"
    guard let url = URL(string: address) else {
      fatalError("The privacy policy's address is invalid")
    }
    return url
  }()

  var body: some View {
    Link(destination: Self.policy) {
      Label("Privacy Policy", systemImage: "hand.raised")
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
  }
}
