// Copyright Justin Bishop, 2026

import Foundation
import Synchronization
import Testing

@testable import PantryDatesKit

// Sentry makes a task, then queues the operation that starts it. The queue raises an exception for an
// operation whose task has already ended, so a closed gate may end a task only once it starts.
struct UploadGateTests {
  // Stands in for the network, which a closed gate keeps every upload from.
  private final class Network: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
      client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
    }

    override func stopLoading() {}
  }

  private let gate = UploadGate()

  // Makes a task, does `beforeStart`, and returns the state the task then has and how it ends.
  private func upload(
    beforeStart: () -> Void = {}
  ) async throws -> (state: URLSessionTask.State, error: URLError.Code?) {
    let session = gate.session(protocols: [Network.self])
    let url = try #require(URL(string: "https://upload.invalid"))
    var state = URLSessionTask.State.completed
    let error = await withCheckedContinuation { continuation in
      let task = session.dataTask(with: url) { _, _, error in
        continuation.resume(returning: (error as? URLError)?.code)
      }
      beforeStart()
      state = task.state
      task.resume()
    }
    return (state, error)
  }

  @Test func letsAnUploadGoWhileOpen() async throws {
    #expect(try await upload().error == .badServerResponse)
  }

  @Test func failsAnUploadOnlyOnceItStarts() async throws {
    gate.close()
    let upload = try await upload()
    #expect(upload.state == .suspended)
    #expect(upload.error == .cancelled)
  }

  @Test func failsAnUploadMadeBeforeItClosed() async throws {
    let upload = try await upload { gate.close() }
    #expect(upload.state == .suspended)
    #expect(upload.error == .cancelled)
  }
}
