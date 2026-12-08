// Shows the shared low-stock warning using the saved threshold.

import SwiftUI

// Keeps one inclusive stock check for both ammunition rows and detail screens.
struct LowStockBadge: View {
    // Default to 20 rounds; a saved Settings choice refreshes visible badges immediately.
    let roundsOnHand: Int
    @AppStorage("lowStockThreshold") private var threshold = 20

    // Include zero stock and exactly the chosen threshold in the warning.
    var body: some View {
        if roundsOnHand <= threshold {
            Text("Low stock")
                .font(.caption).bold()
                .padding(.horizontal, Theme.small).padding(.vertical, Theme.compact)
                .foregroundStyle(Theme.brass)
                .background(Theme.surface, in: Capsule())
                .overlay(Capsule().strokeBorder(Theme.brass))
        }
    }
}
