// Displays both recorded group units with the user's preferred unit first.

import SwiftUI

// Shares unit ordering across session rows, session details, ammo details, and comparisons.
struct GroupSizeLabel: View {
    // Receive paired measurements from the same session or the same set of sessions.
    let inches: Double
    let moa: Double
    var alignment: HorizontalAlignment = .leading
    @AppStorage("groupDisplay") private var groupDisplay = "MOA"

    // Stack the preferred value over a smaller secondary value without changing saved measurements.
    var body: some View {
        // Use two lines so the less prominent unit stays readable.
        VStack(alignment: alignment, spacing: Theme.compact) {
            Text(groupDisplay == "Inches" ? inchesText : moaText)
                .monospacedDigit()
            Text(groupDisplay == "Inches" ? moaText : inchesText)
                .font(.caption).foregroundStyle(Theme.secondaryText).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    // Format the original measured inches consistently on every screen.
    private var inchesText: String {
        "\(inches.formatted(.number.precision(.fractionLength(2)))) in"
    }

    // Format the existing distance-normalized value consistently on every screen.
    private var moaText: String {
        "\(moa.formatted(.number.precision(.fractionLength(2)))) MOA"
    }
}
