// Prepares recorded ammunition summaries, sorting, and numerical comparison badges.

import Foundation
import Observation
import SwiftData

// Uses stable saved strings for the four choices remembered by AppStorage.
enum AmmoComparisonSort: String, CaseIterable {
    // Each choice sorts available values from lowest to highest, with missing values last.
    case bestGroup = "Best Group"
    case averageGroup = "Average Group"
    case lowestSD = "Lowest SD"
    case lowestCost = "Lowest Cost"
}

// Holds a small display snapshot of one ammunition record's existing history.
struct AmmoComparisonSummary {
    // Keep the saved record for stable row identity, names, and chart categories.
    let ammo: Ammo

    // Record known counts and leave missing measurements and prices as nil.
    let sessionCount: Int
    let totalRounds: Int
    let bestGroup: Double?
    let averageGroup: Double?
    // Pair inch values with the same best session and the same measured session set.
    let bestGroupInches: Double?
    let averageGroupInches: Double?
    let averageVelocity: Double?
    let averageSD: Double?
    let costPerRound: Double?
    let roundsOnHand: Int
    let lastSession: Date?

    // Distinguish chart bars even when two ammo records have the same name.
    var chartID: String { String(describing: ammo.persistentModelID) }

    // Calculate a fresh summary from saved history without writing any values back.
    init(ammo: Ammo) {
        self.ammo = ammo
        sessionCount = ammo.sessions.count
        totalRounds = ammo.sessions.reduce(0) { $0 + $1.roundsFired }
        // Find the best session once so both units describe that same recorded group.
        let bestSession = SessionStats.bestGroupSession(ammo.sessions)
        bestGroup = bestSession.flatMap {
            SessionStats.groupMOA(groupInches: $0.groupSizeInches, distanceYards: $0.distanceYards)
        }
        bestGroupInches = bestSession?.groupSizeInches
        averageGroupInches = SessionStats.averageGroupInches(ammo.sessions)
        averageGroup = SessionStats.averageGroupMOA(ammo.sessions)
        // Match ammo detail and Summary by giving each individual reading equal weight.
        averageVelocity = ammo.averageSessionVelocity
        averageSD = SessionStats.averageSDAcrossSessions(ammo.sessions)
        costPerRound = ammo.costPerRound
        roundsOnHand = ammo.roundsOnHand
        lastSession = ammo.sessions.map { $0.date }.max()
    }

    // Select the number used for sorting without treating missing measurements as zero.
    func sortValue(for choice: AmmoComparisonSort) -> Double? {
        switch choice {
        case .bestGroup: bestGroup
        case .averageGroup: averageGroup
        case .lowestSD: averageSD
        case .lowestCost: costPerRound
        }
    }
}

// Keeps comparison logic outside the view while observing the selected firearm's records.
@MainActor
@Observable
final class AmmoComparisonViewModel {
    // Keep the firearm whose ammunition history is being compared.
    let firearm: Firearm

    // Limit this screen to the firearm selected by the user.
    init(firearm: Firearm) {
        self.firearm = firearm
    }

    // Prepare summaries before rendering rows; omit ammunition with no sessions.
    func summaries(sortedBy choice: AmmoComparisonSort) -> [AmmoComparisonSummary] {
        let summaries = firearm.ammo.filter { !$0.sessions.isEmpty }.map { AmmoComparisonSummary(ammo: $0) }
        return summaries.sorted { left, right in
            let leftValue = left.sortValue(for: choice)
            let rightValue = right.sortValue(for: choice)
            switch (leftValue, rightValue) {
            case let (leftNumber?, rightNumber?) where leftNumber != rightNumber:
                return leftNumber < rightNumber
            case (_?, nil):
                return true
            case (nil, _?):
                return false
            default:
                // Use name and creation date for a predictable order when values tie.
                if left.ammo.name != right.ammo.name { return left.ammo.name < right.ammo.name }
                return left.ammo.createdAt < right.ammo.createdAt
            }
        }
    }

    // Award all numerical ties a badge; ignore missing values rather than ranking them as zero.
    static func isLowest(_ value: Double, among values: [Double?]) -> Bool {
        guard let lowest = values.compactMap({ $0 }).min() else { return false }
        return abs(value - lowest) < 0.0000001
    }

    // Identify the highest recorded value without implying a recommendation about ammunition.
    static func isHighest(_ value: Double, among values: [Double?]) -> Bool {
        guard let highest = values.compactMap({ $0 }).max() else { return false }
        return abs(value - highest) < 0.0000001
    }
}
