// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// Turns the app's reports of crashes, hangs, and errors off and on. A menu with it stays open to show
// the change.
struct ProblemReportsToggle: View {
  @Bindable var model: ProblemReportsModel

  var body: some View {
    Toggle("Send Problem Reports", systemImage: "stethoscope", isOn: $model.isOn)
      .menuActionDismissBehavior(.disabled)
  }
}
