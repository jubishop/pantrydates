// Copyright Justin Bishop, 2026

import SwiftUI
import UIKit

extension View {
  // A context menu that ends text editing as it opens. UIKit hides the keyboard under a menu but
  // leaves its text field focused, so it would bring the keyboard back as the menu closes, which
  // can deadlock the app as `endEditing()` says.
  func keyboardSafeContextMenu<Items: View>(@ViewBuilder items: () -> Items) -> some View {
    gesture(MenuTouches()).contextMenu(menuItems: items)
  }
}

private struct MenuTouches: UIGestureRecognizerRepresentable {
  func makeUIGestureRecognizer(context: Context) -> MenuTouchRecognizer { MenuTouchRecognizer() }
}

// Ends editing when the keyboard hides during a touch, or just after one, as it does under the menu
// that the touch opens. SwiftUI doesn't say when a menu opens: its items' `onAppear` runs only the
// first time. This never recognizes, so taps, swipes, scrolling, and the menu work as they do
// without it.
private final class MenuTouchRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
  // A finger that lifts as its press completes opens the menu just after its touch ends.
  private static let menuDelay = Duration.seconds(1)

  private var keyboardWatch: Task<Void, Never>?

  init() {
    super.init(target: nil, action: nil)
    cancelsTouchesInView = false
    delaysTouchesEnded = false
    delegate = self
  }

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
    super.touchesBegan(touches, with: event)
    keyboardWatch?.cancel()
    let keyboardHides = NotificationCenter.default.notifications(
      named: UIResponder.keyboardWillHideNotification
    )
    keyboardWatch = Task {
      for await _ in keyboardHides {
        guard !Task.isCancelled else { return }
        endEditing()
        return
      }
    }
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
    super.touchesEnded(touches, with: event)
    state = .failed
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
    super.touchesCancelled(touches, with: event)
    state = .failed
  }

  // UIKit calls this once each touch is over.
  override func reset() {
    super.reset()
    Task { [keyboardWatch] in
      do {
        try await Task.sleep(for: Self.menuDelay)
      } catch {
        return
      }
      keyboardWatch?.cancel()
    }
  }

  func gestureRecognizer(
    _ gestureRecognizer: UIGestureRecognizer,
    shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
  ) -> Bool { true }
}
