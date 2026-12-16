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

    // Make editable text visibly different from labels and saved values throughout the app.
    struct EntryFieldStyle: ViewModifier {
        // Keep the whole input comfortably sized, with a visible boundary in either appearance.
        func body(content: Content) -> some View {
            content
                .textFieldStyle(.plain)
                .padding(.horizontal, Theme.small)
                .padding(.vertical, Theme.small)
                .frame(maxWidth: .infinity, minHeight: Theme.minimumTap, alignment: .leading)
                .background(Theme.background, in: RoundedRectangle(cornerRadius: Theme.small))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.small)
                        .strokeBorder(Theme.secondaryText, lineWidth: 1)
                        .allowsHitTesting(false)
                }
        }
    }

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

// Adds a small notebook heading while allowing long titles to wrap.
struct NotebookHeader: View {
    // Receive the section title; the rule is only decoration.
    let title: String

    // Keep the heading and remaining rule on the same baseline.
    var body: some View {
        HStack(spacing: Theme.small) {
            Text(title).font(.caption.weight(.semibold).smallCaps())
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
            NotebookRule().frame(minWidth: Theme.medium)
        }
        .foregroundStyle(Theme.secondaryText)
        .textCase(nil)
        .accessibilityAddTraits(.isHeader)
    }
}

// Draws a quiet notebook rule without adding information for VoiceOver.
struct NotebookRule: View {
    // Strengthen decorative rules when Increase Contrast is enabled.
    @Environment(\.colorSchemeContrast) private var contrast

    // Use a thin line that remains separate from the text it supports.
    var body: some View {
        Rectangle().fill(Theme.secondaryText.opacity(contrast == .increased ? 0.65 : 0.25))
            .frame(height: contrast == .increased ? 1 : 0.5)
            .accessibilityHidden(true)
    }
}

// Gives empty-state labels a shared decorative illustration and readable title.
struct NotebookEmptyLabel: View {
    // Keep asset selection and wording with the screen that owns the empty state.
    let title: String
    let image: String

    // Keep illustration size modest so the action remains reachable at larger text sizes.
    var body: some View {
        VStack(spacing: Theme.medium) {
            Image(image).resizable().scaledToFit().frame(width: 120, height: 120)
                .foregroundStyle(Theme.brass).accessibilityHidden(true)
            Text(title).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// Keeps notebook field names quiet and their saved values easy to scan.
struct NotebookField: View {
    // Accept formatted Text so dates, units, and currency keep their existing formatting.
    let title: String
    let value: Text
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Stack labels above values at accessibility sizes to avoid squeezing either column.
    var body: some View {
        VStack(spacing: Theme.small) {
            // Use the same content in a horizontal or vertical native layout.
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.compact))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Theme.medium))
            layout {
                Text(title).foregroundStyle(Theme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                value.foregroundStyle(Theme.text).monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
            }
            NotebookRule()
        }
        .accessibilityElement(children: .combine)
    }
}
