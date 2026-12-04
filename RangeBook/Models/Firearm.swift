// Defines the firearm record that SwiftData saves on this device.

import Foundation
import SwiftData

// Stores one inventory item so it can be shown again after the app closes.
@Model
final class Firearm {
    // These original values identify the record and hold the user's basic details.
    var id: UUID
    var name: String
    var manufacturer: String
    var modelName: String
    var notes: String
    var createdAt: Date

    // Defaults let older records load even though they did not have these details.
    var kind: String = "Rifle"
    var caliber: String = ""
    var barrelLengthInches: Double? = nil
    var twistRate: String = ""
    var sightHeightInches: Double? = nil
    var zeroRangeYards: Double? = nil

    // Track the total rounds recorded through saved sessions.
    var roundCount: Int = 0
    // Let SwiftData keep larger JPEG data outside the main database file.
    @Attribute(.externalStorage) var photoData: Data? = nil

    // Start older firearms with no parts and remove owned parts when this firearm is deleted.
    @Relationship(deleteRule: .cascade, inverse: \Part.firearm)
    var parts: [Part] = []

    // Older firearms start with no ammo; deleting a firearm also removes its ammo records.
    @Relationship(deleteRule: .cascade, inverse: \Ammo.firearm)
    var ammo: [Ammo] = []

    // Count nested sessions for a complete firearm deletion confirmation.
    var sessionCount: Int {
        ammo.reduce(0) { $0 + $1.sessions.count }
    }

    // Calculate the total from current part costs so it cannot become an outdated stored value.
    var buildCost: Double {
        parts.reduce(0) { $0 + ($1.cost ?? 0) }
    }

    // Gives a new firearm its own ID and date, with optional details left blank.
    init(
        name: String,
        manufacturer: String = "",
        modelName: String = "",
        notes: String = ""
    ) {
        self.id = UUID()
        self.name = name
        self.manufacturer = manufacturer
        self.modelName = modelName
        self.notes = notes
        self.createdAt = Date()
    }
}
