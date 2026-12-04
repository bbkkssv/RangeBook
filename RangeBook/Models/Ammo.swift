// Stores purchased ammunition details and calculates purchase costs for display.

import Foundation
import SwiftData

// Keeps one ammunition record linked to its firearm in local storage.
@Model
final class Ammo {
    // Identify the product using the details printed on its packaging.
    var name: String
    var brand: String = ""
    var bulletWeightGrains: Double
    var bulletType: String = ""
    var ballisticCoefficient: Double? = nil
    var advertisedVelocityFPS: Double? = nil
    var lotNumber: String = ""

    // Record the purchase and remaining inventory independently.
    var pricePaid: Double = 0
    var roundsPurchased: Int = 0
    var roundsOnHand: Int = 0

    // Keep personal notes, creation time, and the optional owning firearm.
    var notes: String = ""
    var createdAt: Date = Date()
    var firearm: Firearm? = nil

    // Existing ammo starts with no sessions; deleting it also deletes its session history.
    @Relationship(deleteRule: .cascade, inverse: \RangeSession.ammo)
    var sessions: [RangeSession] = []

    // Keep history newest first before passing it to the list.
    var newestSessions: [RangeSession] {
        sessions.sorted { $0.date > $1.date }
    }

    // Find the smallest recorded group in MOA without storing a stale summary.
    var bestGroupMOA: Double? {
        guard let session = SessionStats.bestGroupSession(sessions) else { return nil }
        return SessionStats.groupMOA(groupInches: session.groupSizeInches, distanceYards: session.distanceYards)
    }

    // Average all individual readings so sessions with more readings have their proper weight.
    var averageSessionVelocity: Double? {
        SessionStats.average(sessions.flatMap { $0.velocities })
    }

    // Formula: cost per round = price paid ÷ rounds purchased; missing prices have no result.
    var costPerRound: Double? {
        guard pricePaid > 0, roundsPurchased > 0 else { return nil }
        return pricePaid / Double(roundsPurchased)
    }

    // Formula: cost per 100 = cost per round × 100; keep missing prices as nil.
    var costPer100: Double? {
        costPerRound.map { $0 * 100 }
    }

    // Require a name and recorded bullet weight when creating a new item.
    init(name: String, bulletWeightGrains: Double) {
        self.name = name
        self.bulletWeightGrains = bulletWeightGrains
    }
}
