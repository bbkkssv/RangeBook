// Prepares filtered inventory totals and recorded measurements for the Summary tab.

import Foundation
import Observation
import SwiftData

// Holds one recorded group with stable identity so chart updates preserve its date and series.
struct SummaryGroupPoint {
    // Keep display labels separate from saved identities.
    let id: PersistentIdentifier
    let ammoID: String
    let label: String
    let date: Date
    let moa: Double
    let inches: Double
}

// Holds one labeled bar for either an ammunition average or a part category total.
struct SummaryBar {
    // Use a stable key so identically named ammunition records remain separate.
    let id: String
    let label: String
    let value: Double
}

// Collects one filtered snapshot so all cards and charts use the same records.
struct SummaryData {
    // Store display totals and chart values without changing any saved models.
    let roundsFired: Int
    let buildCost: Double
    let roundsOnHand: Int
    let groups: [SummaryGroupPoint]
    let velocities: [SummaryBar]
    let categories: [SummaryBar]
}

// Owns the selected firearm and calculates summaries from the view's live query.
@MainActor @Observable
final class SummaryViewModel {
    // A missing selection means all firearms; the existing UUID identifies an individual firearm.
    var selectedFirearmID: UUID?

    // Sum only the selected inventory and reuse the existing historical measurement formulas.
    func summary(for firearms: [Firearm]) -> SummaryData {
        let selected = firearms.filter { selectedFirearmID == nil || $0.id == selectedFirearmID }
        let ammo = selected.flatMap { $0.ammo }.sorted {
            if $0.name != $1.name { return $0.name < $1.name }
            return $0.createdAt < $1.createdAt
        }
        // Count each name once instead of searching the whole list for every chart label.
        var nameCounts: [String: Int] = [:]
        for record in ammo {
            nameCounts[record.name, default: 0] += 1
        }
        var groups: [SummaryGroupPoint] = []
        var velocities: [SummaryBar] = []
        for (index, record) in ammo.enumerated() {
            let key = String(describing: record.persistentModelID)
            // Number duplicate names so both their chart lines and legend entries stay distinct.
            let duplicate = nameCounts[record.name, default: 0] > 1
            let label = duplicate ? "\(record.name) (\(index + 1))" : record.name
            for session in record.sessions {
                if let moa = SessionStats.groupMOA(groupInches: session.groupSizeInches,
                                                   distanceYards: session.distanceYards) {
                    groups.append(SummaryGroupPoint(id: session.persistentModelID, ammoID: key,
                                                    label: label, date: session.date, moa: moa,
                                                    inches: session.groupSizeInches ?? 0))
                }
            }
            // Match ammo detail: every individual chronograph reading has equal weight.
            if let mean = record.averageSessionVelocity {
                velocities.append(SummaryBar(id: key, label: label, value: mean))
            }
        }
        // Category cost = sum of known part costs; missing prices are not zero-price observations.
        var categoryCosts: [String: Double] = [:]
        for part in selected.flatMap({ $0.parts }) {
            if let cost = part.cost {
                categoryCosts[part.category, default: 0] += cost
            }
        }
        // Turn each category total into one bar, keeping the existing highest-first order.
        let categories = categoryCosts.map { category, cost in
            SummaryBar(id: category, label: category, value: cost)
        }.sorted { first, second in
            if first.value == second.value { return first.label < second.label }
            return first.value > second.value
        }
        // Totals = sums of firearm round counts, computed build costs, and current ammunition stock.
        return SummaryData(
            roundsFired: selected.reduce(0) { $0 + $1.roundCount },
            buildCost: selected.reduce(0) { $0 + $1.buildCost },
            roundsOnHand: ammo.reduce(0) { $0 + $1.roundsOnHand },
            groups: groups.sorted { $0.date < $1.date },
            velocities: velocities,
            categories: categories
        )
    }
}
