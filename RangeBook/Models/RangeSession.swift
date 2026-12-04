// Stores historical range notes and the inventory adjustment made by each session.

import Foundation
import SwiftData

// Keeps one recorded range visit linked to its ammunition.
@Model
final class RangeSession {
    // Record when and where the session took place, with required shooting totals.
    var date: Date = Date()
    var location: String = ""
    var distanceYards: Double
    var roundsFired: Int

    // Keep optional measured results and conditions without inventing missing data.
    var groupSizeInches: Double? = nil
    var velocities: [Double] = []
    var temperatureF: Double? = nil
    var notes: String = ""
    var ammo: Ammo? = nil

    // Remember the actual stock deduction so reversing a clamped subtraction restores only that amount.
    var inventoryRoundsDeducted: Int = 0

    // Identify sessions by their saved date and distance in navigation and confirmations.
    var displayTitle: String {
        "\(date.formatted(.dateTime.month(.abbreviated).day())) · \(distanceYards.formatted()) yd"
    }

    // Start with the two required measurements; the form supplies the remaining details.
    init(distanceYards: Double, roundsFired: Int) {
        self.distanceYards = distanceYards
        self.roundsFired = roundsFired
    }

    // Apply only the difference from the old round count; never subtract more stock than is available.
    func applyRoundChange(from oldRounds: Int) {
        guard let ammo else { return }
        let difference = roundsFired - oldRounds
        if let firearm = ammo.firearm {
            firearm.roundCount = max(0, firearm.roundCount + difference)
        }
        if difference > 0 {
            let deduction = min(ammo.roundsOnHand, difference)
            ammo.roundsOnHand -= deduction
            inventoryRoundsDeducted += deduction
        } else if difference < 0 {
            let restoration = min(inventoryRoundsDeducted, -difference)
            ammo.roundsOnHand += restoration
            inventoryRoundsDeducted -= restoration
        }
    }

    // Reverse the recorded count changes before deletion, including deletion through the owning ammo.
    func reverseCounts() {
        guard let ammo else { return }
        if let firearm = ammo.firearm {
            firearm.roundCount = max(0, firearm.roundCount - roundsFired)
        }
        ammo.roundsOnHand += inventoryRoundsDeducted
        inventoryRoundsDeducted = 0
    }
}
