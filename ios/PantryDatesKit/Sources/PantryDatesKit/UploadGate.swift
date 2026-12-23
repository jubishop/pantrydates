// Copyright Justin Bishop, 2026

import Foundation
import Synchronization

// Lets one start of Sentry upload until the gate closes. It cancels every upload from then on, so
// what Sentry would send as it stops stays on the device instead.
final class UploadGate: NSObject, URLSessionTaskDelegate {
  private struct State {
    var isOpen = true
    weak var session: URLSession?
  }

  private let state = Mutex(State())

  func close() {
    let session = state.withLock { state in
      state.isOpen = false
      return state.session
    }
    session?
      .getAllTasks { tasks in
        for task in tasks { task.cancel() }
      }
  }

  // The session calls this before the task can start.
  func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {
    let isOpen = state.withLock { state in
      state.session = session
      return state.isOpen
    }
    if !isOpen { task.cancel() }
  }
}
