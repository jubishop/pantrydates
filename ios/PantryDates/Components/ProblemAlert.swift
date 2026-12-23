// Copyright Justin Bishop, 2026

import SwiftUI

extension View {
  // Says what went wrong with a change, until the person has read it.
  func problemAlert(_ problem: Binding<String?>) -> some View {
    alert(
      "Something Went Wrong",
      isPresented: Binding(
        get: { problem.wrappedValue != nil },
        set: { shown in if !shown { problem.wrappedValue = nil } }
      ),
      presenting: problem.wrappedValue
    ) { _ in
      Button("OK") {}
    } message: { text in
      Text(text)
    }
  }
}
