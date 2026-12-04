// Displays a firearm photo or a category symbol in a rounded inventory thumbnail.

import SwiftUI

// Keeps row images the same size whether a photo has been saved or not.
struct FirearmThumbnail: View {
    // Read only the image and kind needed for this thumbnail.
    let photoData: Data?
    let kind: String

    // Crop photos to a square and use available SF Symbols for category placeholders.
    var body: some View {
        // Keep both branches inside the same tinted square.
        ZStack {
            Theme.oliveTint
            if let photoData, let image = UIImage(data: photoData) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                // Use hunting and target symbols because this SDK has no standalone rifle or pistol symbols.
                Image(systemName: kind == "Pistol" ? "target" : "figure.hunting")
                    .font(.title2).foregroundStyle(Theme.olive)
            }
        }
        .frame(width: 60, height: 60)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
        .accessibilityHidden(true)
    }
}
