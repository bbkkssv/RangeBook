// Shares the form's visible label and expanding text entry layout.

import SwiftUI

// Keeps ordinary text fields consistent without moving validation or saving out of the form.
struct LabeledTextField: View {
    // Use one title for the visible label and VoiceOver, and bind directly to the existing draft.
    let title: LocalizedStringKey
    @Binding var text: String

    // Ordinary fields start at one line; notes reserve three lines and can keep growing.
    var minimumLines = 1

    // Keep the label above the entry so it remains visible while the user types.
    var body: some View {
        // Let both the label and entry grow with the user's text size.
        VStack(alignment: .leading, spacing: Theme.compact) {
            Text(title).font(.subheadline)
            TextField(title, text: $text, prompt: Text("Tap to type").foregroundStyle(Theme.secondaryText), axis: .vertical)
                .lineLimit(minimumLines...)
                .accessibilityLabel(Text(title))
                .modifier(Theme.EntryFieldStyle())
        }
    }
}
