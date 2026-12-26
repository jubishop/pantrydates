// Copyright Justin Bishop, 2026

import SwiftUI
import Testing
import UIKit

@testable import PantryDates

@MainActor
struct ListColumnsTests {
  // The window is the size of iPhone Duo's inner display held upright, the narrowest iPhone screen
  // that shows both columns. When they don't fit, the list covers the details, and a tab opened later
  // shows no list at all.
  @Test func fitsBothColumnsOnIPhoneDuo() async throws {
    let scenes = UIApplication.shared.connectedScenes
    let scene = try #require(scenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    window.frame = CGRect(x: 0, y: 0, width: 669, height: 951)
    window.traitOverrides.horizontalSizeClass = .regular
    let screen = Screen(
      rootView: ListColumns(search: .constant("")) {
        List { Text("Rice") }
      } details: {
        Text("Details")
      }
    )
    window.rootViewController = screen
    window.isHidden = false
    defer { window.isHidden = true }
    for await _ in screen.appeared.stream {}

    let split = try #require(splitView(in: screen))
    #expect(!split.isCollapsed)
    #expect(split.displayMode == .oneBesideSecondary)
  }

  private func splitView(in controller: UIViewController) -> UISplitViewController? {
    if let split = controller as? UISplitViewController { return split }
    return controller.children.lazy.compactMap(splitView).first
  }
}

// Says when it has finished appearing, since UIKit logs a fault when a window hides before then.
private final class Screen<Content: View>: UIHostingController<Content> {
  let appeared = AsyncStream.makeStream(of: Void.self)

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    appeared.continuation.finish()
  }
}
