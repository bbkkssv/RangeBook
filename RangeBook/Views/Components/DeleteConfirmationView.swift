// Shows the existing delete confirmation with readable colors and large touch targets.

import SwiftUI

// Keeps confirmation styling consistent without owning or changing any saved records.
struct DeleteConfirmationView: View {
    // Receive the same wording and actions that the calling screen already used.
    let title: String
    let message: String
    let buttonTitle: String
    @Binding var isPresented: Bool
    let delete: () -> Void
    let cancel: () -> Void

    // Let the confirmation grow or scroll when accessibility text needs more room.
    var body: some View {
        ScrollView {
            // Keep the warning and both choices together in one readable Surface card.
            VStack(alignment: .leading, spacing: Theme.medium) {
                Text(title)
                    .font(.title3).bold()
                    .foregroundStyle(Theme.text)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .foregroundStyle(Theme.secondaryText)

                // Extra height keeps the target above 44 points after the system scales a presented sheet.
                // Close the confirmation before calling the screen's unchanged delete action.
                Button(role: .destructive) {
                    isPresented = false
                    delete()
                } label: {
                    Text(buttonTitle)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: Theme.minimumTap + Theme.small)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.error)

                // Cancel without saving, using the screen's existing selection cleanup.
                Button(role: .cancel) {
                    isPresented = false
                    cancel()
                } label: {
                    Text("Cancel")
                        .frame(maxWidth: .infinity, minHeight: Theme.minimumTap + Theme.small)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.brass)
            }
            .fixedSize(horizontal: false, vertical: true)
            .modifier(Theme.CardStyle())
            .padding(Theme.medium)
        }
        .background(Theme.background)
        .monospacedDigit()
        .presentationBackground(Theme.background)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
