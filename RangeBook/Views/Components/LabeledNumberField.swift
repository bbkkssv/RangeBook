// Provides a reusable number entry row with a label and validation message.

import SwiftUI

// Shares the parent's draft text through a binding so every number field behaves alike.
struct LabeledNumberField: View {
    // The parent supplies the field's label and any error found during validation.
    let title: LocalizedStringKey
    let error: String?

    // Write edits directly back to the parent's text without converting while typing.
    @Binding var text: String

    // Let required fields say so while existing optional fields keep their usual prompt.
    var placeholder: LocalizedStringKey = "Optional"

    // Let signed values use a keyboard with a minus key while other fields keep the decimal pad.
    var keyboardType: UIKeyboardType = .decimalPad

    // Build the labeled input and show feedback when the draft is invalid.
    var body: some View {
        // Keep the label, input, and error together in a single form row.
        VStack(alignment: .leading, spacing: Theme.compact) {
            Text(title)
            TextField(title, text: $text, prompt: Text(placeholder).foregroundStyle(Theme.secondaryText))
                .frame(minHeight: Theme.minimumTap)
                .monospacedDigit()
                .keyboardType(keyboardType)
                .accessibilityLabel(Text(title))
            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Theme.error)
            }
        }
    }
}
