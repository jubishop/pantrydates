// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// The app once it has launched: its two lists, or why its food didn't open.
struct RootView: View {
  let launch: LaunchModel
  @Environment(\.scenePhase) private var scenePhase
  @State private var today = CalendarDay.today

  var body: some View {
    Group {
      switch launch.state {
      case .ready(let services): MainView(services: services)
      case .failed(let problem): LaunchFailedView(problem: problem) { launch.tryAgain() }
      }
    }
    .environment(\.today, today)
    .onChange(of: scenePhase) { today = .today }
    .task {
      // Midnight, and a change of the clock or time zone.
      let changes = NotificationCenter.default
        .notifications(named: UIApplication.significantTimeChangeNotification).map { _ in }
      for await _ in changes { today = .today }
    }
  }
}
