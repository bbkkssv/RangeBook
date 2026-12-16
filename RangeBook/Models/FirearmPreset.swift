// Describes an offline form template, not a saved SwiftData firearm.

import Foundation

// Decode the catalog's product details without creating inventory records.
struct FirearmPreset: Codable, Identifiable {
    // Keep catalog identity separate from every saved firearm's UUID.
    let presetID: String
    let displayName: String
    let manufacturer: String
    let modelName: String
    let kind: String
    let caliber: String
    let barrelLengthInches: Double?
    let twistRate: String?
    let configuration: String
    let verified: Bool

    // Give picker rows stable identities using the catalog's own ID.
    var id: String { presetID }

    // Remove only a whole number's trailing .0, retaining decimal barrel lengths.
    var barrelLengthText: String {
        guard let barrelLengthInches else { return "" }
        let text = String(barrelLengthInches)
        return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
    }
}

// Decode the versioned JSON envelope around the preset list.
struct FirearmPresetCatalog: Codable {
    // Keep catalog versions available without adding them to saved firearm records.
    let schemaVersion: Int
    let catalogVersion: String
    let presets: [FirearmPreset]
}
