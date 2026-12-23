// Copyright Justin Bishop, 2026

import UIKit

// Ends text editing. iOS 26 and 27 can deadlock an app that brings its keyboard back while SwiftUI
// animates, as when a sheet closes over a focused text field, so call this before opening one.
func endEditing() {
  UIApplication.shared.sendAction(
    #selector(UIResponder.resignFirstResponder),
    to: nil,
    from: nil,
    for: nil
  )
}
