// Displays a saved photo or a readable caliber tile in the firearm list.

import SwiftUI

// Gives records without photos a notebook-style identifier.
struct FirearmThumbnail: View {
    // Read only the image and caliber; scale the tile with the user's text size.
    let photoData: Data?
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

    // Preserve photo cropping and allow unfamiliar caliber names to wrap in the fallback tile.
    var body: some View {
        if let photoData, let image = UIImage(data: photoData) {
            Image(uiImage: image).resizable().scaledToFill()
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
                .accessibilityHidden(true)
        } else {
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
}
