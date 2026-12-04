// Calculates descriptive statistics from recorded range measurements.

import Foundation

// Shares small, stateless formulas between session forms, rows, and detail screens.
enum SessionStats {
    // Formula: MOA = group inches ÷ (distance yards ÷ 100 × 1.047).
    static func groupMOA(groupInches: Double?, distanceYards: Double) -> Double? {
        guard let groupInches, groupInches.isFinite, groupInches >= 0,
              distanceYards.isFinite, distanceYards > 0 else { return nil }
        return groupInches / (distanceYards / 100 * 1.047)
    }

    // Formula: average = sum of readings ÷ number of readings; no readings means no result.
    static func average(_ readings: [Double]) -> Double? {
        guard !readings.isEmpty else { return nil }
        return readings.reduce(0, +) / Double(readings.count)
    }

    // Formula: extreme spread = highest reading − lowest reading.
    static func extremeSpread(_ readings: [Double]) -> Double? {
        guard let lowest = readings.min(), let highest = readings.max() else { return nil }
        return highest - lowest
    }

    // Formula: sample SD = sqrt(sum((reading − mean)²) ÷ (count − 1)).
    // Only show SD for at least three readings, as required by the app.
    static func standardDeviation(_ readings: [Double]) -> Double? {
        guard readings.count >= 3, let mean = average(readings) else { return nil }
        let squaredDifferences = readings.reduce(0) { total, reading in
            total + (reading - mean) * (reading - mean)
        }
        return sqrt(squaredDifferences / Double(readings.count - 1))
    }

    // Formula: average group = sum of each recorded group's MOA ÷ number of recorded groups.
    static func averageGroupMOA(_ sessions: [RangeSession]) -> Double? {
        average(sessions.compactMap {
            groupMOA(groupInches: $0.groupSizeInches, distanceYards: $0.distanceYards)
        })
    }

    // Select the smallest MOA group so the paired inch value comes from that same session.
    static func bestGroupSession(_ sessions: [RangeSession]) -> RangeSession? {
        sessions.filter {
            groupMOA(groupInches: $0.groupSizeInches, distanceYards: $0.distanceYards) != nil
        }.min {
            (groupMOA(groupInches: $0.groupSizeInches, distanceYards: $0.distanceYards) ?? .infinity)
                < (groupMOA(groupInches: $1.groupSizeInches, distanceYards: $1.distanceYards) ?? .infinity)
        }
    }

    // Formula: average inches = sum of recorded group inches ÷ number of measured groups.
    static func averageGroupInches(_ sessions: [RangeSession]) -> Double? {
        average(sessions.compactMap {
            guard groupMOA(groupInches: $0.groupSizeInches, distanceYards: $0.distanceYards) != nil else { return nil }
            return $0.groupSizeInches
        })
    }

    // Formula: session-average velocity = sum of session means ÷ sessions with readings.
    // Each session has equal weight here; sessions without readings are excluded.
    static func averageVelocityAcrossSessions(_ sessions: [RangeSession]) -> Double? {
        average(sessions.compactMap { average($0.velocities) })
    }

    // Formula: average SD = sum of eligible session sample SDs ÷ eligible session count.
    // A session needs at least three readings to contribute an SD.
    static func averageSDAcrossSessions(_ sessions: [RangeSession]) -> Double? {
        average(sessions.compactMap { standardDeviation($0.velocities) })
    }
}
