// Holds the app's named colors, shared spacing, and one simple card treatment.

import SwiftUI

// Keeps visual choices in one place without managing application state.
enum Theme {
    // Asset colors automatically follow Light, Dark, and Increase Contrast.
    static let background = Color("Background")
    static let surface = Color("Surface")
    static let brass = Color("Brass")
    static let olive = Color("Olive")
    static let oliveTint = Color("OliveTint")
    static let error = Color("Error")
    // System swipe icons stay white, so their red fill must remain dark in every appearance.
    static let destructiveFill = Color("DestructiveFill")
    static let secondaryText = Color("SecondaryText")
    static let text = Color("PrimaryText")

    // Use the same four gaps throughout forms, rows, and cards.
    static let compact: CGFloat = 4
    static let small: CGFloat = 8
    static let medium: CGFloat = 16
    static let large: CGFloat = 24

    // Keep card corners, touch targets, and prominent values consistent.
    static let cornerRadius: CGFloat = 14
    static let minimumTap: CGFloat = 44
    static let statNumber = Font.title2.bold().monospacedDigit()
    static let rowInsets = EdgeInsets(top: small, leading: medium, bottom: small, trailing: medium)

    // Give ordinary content and detail-section rows the same padded Surface card.
    struct CardStyle: ViewModifier {
        // Add flexible width and shared padding without imposing a fixed text height.
        func body(content: Content) -> some View {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Theme.medium)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
        }
    }
}
