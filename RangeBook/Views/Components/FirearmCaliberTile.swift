// Displays a readable caliber tile in the firearm list.

import SwiftUI

// Gives each firearm a notebook-style identifier.
struct FirearmCaliberTile: View {
    // Read the caliber and scale the tile with the user's text size.
    let caliber: String
    @ScaledMetric(relativeTo: .caption) private var side: CGFloat = 60

    // Shorten common caliber names while keeping the complete name for VoiceOver.
    private var tileText: String {
        switch caliber.trimmingCharacters(in: .whitespacesAndNewlines) {
        case "5.56 NATO": return "5.56"
        case "9mm Luger": return "9mm"
        case ".223 Wylde": return ".223W"
        case "": return "—"
        default: return caliber
        }
    }

    // Let unfamiliar caliber names wrap so their identifying text remains readable.
    var body: some View {
        Text(tileText).font(.caption.bold().monospaced())
            .multilineTextAlignment(.center)
            .padding(Theme.compact)
            .frame(width: side)
            .frame(minHeight: side)
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(Theme.olive)
            .background(Theme.oliveTint, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
            .accessibilityLabel(caliber.isEmpty ? "Caliber not recorded" : caliber)
    }
}
