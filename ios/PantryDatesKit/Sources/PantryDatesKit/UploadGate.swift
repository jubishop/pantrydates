// Copyright Justin Bishop, 2026

import Foundation
import Synchronization

// Lets one start of Sentry upload until the gate closes. It fails every upload from then on, so what
// Sentry would send as it stops stays on the device instead.
final class UploadGate: NSObject, URLSessionTaskDelegate {
  // Fails an upload of a closed gate as it starts, in place of the network. One canceled any sooner
  // can end before Sentry queues the operation that starts it, which raises an exception.
  private final class ClosedGate: URLProtocol {
    static let ids = Mutex<Set<String>>([])

    override class func canInit(with task: URLSessionTask) -> Bool {
      guard let id = task.taskDescription else { return false }
      return ids.withLock { $0.contains(id) }
    }

    override class func canInit(with request: URLRequest) -> Bool { false }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
      client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
    }

    override func stopLoading() {}
  }

  private struct State {
    weak var session: URLSession?
  }

  private let id = UUID().uuidString
  private let state = Mutex(State())

  // The session for Sentry to upload with. `protocols` can answer in the network's place.
  func session(protocols: [AnyClass] = []) -> URLSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses =
      [ClosedGate.self] + protocols + (configuration.protocolClasses ?? [])
    let session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
    state.withLock { $0.session = session }
    return session
  }

  func close() {
    _ = ClosedGate.ids.withLock { $0.insert(id) }
    let session = state.withLock { $0.session }
    session?
      .getAllTasks { tasks in
        for task in tasks where task.state == .running { task.cancel() }
      }
  }

  // The session calls this before the task can start.
  func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {
    task.taskDescription = id
  }
}
