// Copyright Justin Bishop, 2026

import Foundation
import Observation

// Sends feedback: to Sentry from a build that reports, or nowhere when a UI test asks for that.
public protocol FeedbackSender: Sendable {
  func send(_ message: String)
}

// Accepts feedback and drops it, for UI tests of Pantry Dates Dev, which never starts Sentry.
struct FakeFeedbackSender: FeedbackSender {
  func send(_ message: String) {}
}

// The Send Feedback form: the person writes a message. It takes no screenshots, which would show
// the food's names and notes. A build that doesn't report, such as Pantry Dates Dev, has no sender,
// so its form says so and Send stays off.
@MainActor
@Observable
public final class FeedbackModel: Identifiable {
  public enum Phase: Equatable, Sendable {
    case composing
    case sent
  }

  // How the message's length compares with Sentry's limit.
  public enum MessageLength: Equatable, Sendable {
    // Short of the limit by enough that the form shows no count.
    case short
    case nearLimit(count: Int)
    // Send stays off until the person shortens the message.
    case overLimit(count: Int)
  }

  public static let maximumMessageLength = 4096
  // The form shows the count from 90% of the limit.
  static let messageCountThreshold = 3687

  public var message = ""
  public private(set) var phase = Phase.composing
  @ObservationIgnored private let sender: (any FeedbackSender)?

  public init(sender: (any FeedbackSender)?) {
    self.sender = sender
  }

  public var isAvailable: Bool { sender != nil }

  // Sentry drops feedback over its limit, which it counts in Unicode code points, as Unicode
  // scalars are. The form never shortens a message: the person chooses what to cut.
  public var messageLength: MessageLength {
    let count = trimmedMessage.unicodeScalars.count
    if count > Self.maximumMessageLength { return .overLimit(count: count) }
    if count >= Self.messageCountThreshold { return .nearLimit(count: count) }
    return .short
  }

  public var canSend: Bool {
    guard isAvailable, phase == .composing, !trimmedMessage.isEmpty else { return false }
    switch messageLength {
    case .short, .nearLimit: return true
    case .overLimit: return false
    }
  }

  // Whether closing the form would lose something.
  public var hasDraft: Bool { phase == .composing && !trimmedMessage.isEmpty }

  public func send() {
    guard canSend, let sender else { return }
    sender.send(trimmedMessage)
    message = ""
    phase = .sent
  }

  private var trimmedMessage: String {
    message.trimmingCharacters(in: .whitespacesAndNewlines)
  }
}
