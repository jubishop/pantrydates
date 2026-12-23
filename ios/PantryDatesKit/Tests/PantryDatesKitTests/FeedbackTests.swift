// Copyright Justin Bishop, 2026

import Foundation
import Synchronization
import Testing

@testable import PantryDatesKit

@MainActor
struct FeedbackTests {
  @Test func sendsTheTrimmedMessage() {
    let sender = RecordingFeedbackSender()
    let model = FeedbackModel(sender: sender)
    #expect(!model.hasDraft)
    model.message = "\n Dates are hard to change "
    #expect(model.hasDraft)

    model.send()

    #expect(sender.sent == ["Dates are hard to change"])
    #expect(model.phase == .sent)
    #expect(!model.hasDraft)
    #expect(!model.canSend)
  }

  @Test(arguments: ["", " \n "])
  func waitsForAMessage(_ message: String) {
    let sender = RecordingFeedbackSender()
    let model = FeedbackModel(sender: sender)
    model.message = message

    model.send()

    #expect(!model.canSend)
    #expect(sender.sent.isEmpty)
    #expect(model.phase == .composing)
  }

  @Test func aBuildWithNoSenderSendsNothing() {
    let model = FeedbackModel(sender: nil)
    model.message = "Hello"

    model.send()

    #expect(!model.isAvailable)
    #expect(!model.canSend)
    #expect(model.phase == .composing)
    #expect(model.message == "Hello")
  }

  // Sentry counts a message in Unicode code points: an emoji is one, and a decomposed é two.
  @Test func countsTheMessageAsSentryDoes() {
    let sender = RecordingFeedbackSender()
    let model = FeedbackModel(sender: sender)
    model.message = String(repeating: "a", count: 3686) + "  "
    #expect(model.messageLength == .short)
    model.message = String(repeating: "a", count: 3687)
    #expect(model.messageLength == .nearLimit(count: 3687))
    model.message = "🥛" + String(repeating: "a", count: 4093) + "e\u{301}\n"
    #expect(model.messageLength == .nearLimit(count: 4096))
    #expect(model.canSend)

    let long = String(repeating: "a", count: 4095) + "e\u{301}"
    model.message = long
    #expect(model.messageLength == .overLimit(count: 4097))
    #expect(!model.canSend)
    model.send()
    #expect(sender.sent.isEmpty)
    #expect(model.message == long)
  }
}

private final class RecordingFeedbackSender: FeedbackSender {
  private let messages = Mutex<[String]>([])

  var sent: [String] { messages.withLock { $0 } }

  func send(_ message: String) {
    messages.withLock { $0.append(message) }
  }
}
