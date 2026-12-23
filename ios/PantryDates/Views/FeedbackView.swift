// Copyright Justin Bishop, 2026

import PantryDatesKit
import SwiftUI

// The Send Feedback form, as a sheet over the current items. After sending, it thanks the person.
struct FeedbackView: View {
  @Bindable var model: FeedbackModel
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      Group {
        switch model.phase {
        case .composing: form
        case .sent:
          MessageView(
            title: "Thanks for Your Feedback",
            systemImage: "checkmark.circle",
            text: "It's on its way, or goes once this device is back online."
          )
        }
      }
      .navigationTitle("Send Feedback")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar { toolbar }
    }
    .interactiveDismissDisabled(model.hasDraft)
  }

  private var form: some View {
    Form {
      if !model.isAvailable {
        Section {
          Text("This build sends no feedback. Send it from the TestFlight build.")
        }
      }
      Section {
        TextField("Your Feedback", text: $model.message, axis: .vertical)
          .lineLimit(5...)
          // Once it has text, VoiceOver would read only that.
          .accessibilityLabel("Your Feedback")
      } footer: {
        if model.isAvailable { footer }
      }
    }
  }

  // It says who gets the message for as long as someone can send it.
  private var footer: some View {
    VStack(alignment: .leading) {
      messageCount
      Text(
        """
        When you tap Send, your message goes to the developer through Sentry. AI services, such as \
        Anthropic's Claude, may read it, so leave out anything private. Details of the app and \
        device go too, never your food or its notes.
        """
      )
      .foregroundStyle(.muted)
      PrivacyPolicyLink()
    }
  }

  @ViewBuilder private var messageCount: some View {
    let limit = FeedbackModel.maximumMessageLength
    switch model.messageLength {
    case .short:
      EmptyView()
    case .nearLimit(let count):
      Text("\(count) of \(limit) characters")
        .foregroundStyle(.muted)
    case .overLimit(let count):
      Text("\(count) of \(limit) characters. Shorten your message to send it.")
        .foregroundStyle(.danger)
    }
  }

  @ToolbarContentBuilder private var toolbar: some ToolbarContent {
    switch model.phase {
    case .composing:
      ToolbarItem(placement: .cancellationAction) {
        Button("Cancel", systemImage: "xmark", role: .cancel) {
          endEditing()
          dismiss()
        }
      }
      ToolbarItem(placement: .confirmationAction) {
        Button("Send", systemImage: "paperplane", role: .confirm) {
          endEditing()
          model.send()
        }
        .disabled(!model.canSend)
      }
    case .sent:
      ToolbarItem(placement: .confirmationAction) {
        Button("Done", systemImage: "checkmark", role: .confirm) { dismiss() }
      }
    }
  }
}
