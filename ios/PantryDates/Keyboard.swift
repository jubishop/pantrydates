// Copyright Justin Bishop, 2026

import SwiftUI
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

extension Binding {
  // The selection of a list whose rows open their details. It ends editing as a tapped row is
  // picked, before its details are pushed.
  func endingEditing<ID: Sendable>() -> Self where Value == ID? {
    Binding(
      get: { wrappedValue },
      set: { picked, transaction in
        if picked != nil { endEditing() }
        self.transaction(transaction).wrappedValue = picked
      }
    )
  }
}
