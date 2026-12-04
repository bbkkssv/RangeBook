// Defines a saved part and keeps all category names and icons in one place.

import Foundation
import SwiftData

// Stores one inventory part and links it to the firearm that owns it.
@Model
final class Part {
    // Keep the identifying details and optional purchase cost for this part.
    var name: String
    var category: String
    var maker: String = ""
    var cost: Double? = nil

    // Record when the part was installed and any extra information entered by the user.
    var installedOn: Date = Date()
    var notes: String = ""

    // The inverse relationship lets SwiftData keep the firearm's parts list in sync.
    var firearm: Firearm? = nil

    // Use this one ordered list for both the picker choices and the row icons.
    static let categories: [(name: String, symbol: String)] = [
        ("Barrel", "rectangle"),
        ("Upper", "rectangle.tophalf.filled"),
        ("Lower", "rectangle.bottomhalf.filled"),
        ("Bolt Carrier Group", "gearshape"),
        ("Trigger", "hand.point.up"),
        ("Handguard", "hand.raised"),
        ("Stock or Brace", "rectangle.portrait"),
        ("Optic", "scope"),
        ("Muzzle Device", "circle.dotted"),
        ("Magazine", "rectangle.stack"),
        ("Other", "wrench.and.screwdriver")
    ]

    // Look up the category icon so every row uses the same mapping as the picker.
    var categorySymbol: String {
        Self.categories.first { $0.name == category }?.symbol ?? "wrench.and.screwdriver"
    }

    // Create a part with sensible blank defaults; the form assigns its saved details.
    init(name: String, category: String = "Other") {
        self.name = name
        self.category = category
    }
}
