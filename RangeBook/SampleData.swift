// Creates the requested demo inventory and removes records only when Settings confirms erasure.

import Foundation
import SwiftData

// Keeps all sample values together without adding a separate storage layer.
enum SampleData {
    // Stable IDs identify samples even after renaming; no database schema change is needed.
    private static let recceID = UUID(uuid: (82, 66, 83, 65, 77, 80, 76, 69, 0, 0, 0, 0, 0, 0, 0, 1))
    private static let sprID = UUID(uuid: (82, 66, 83, 65, 77, 80, 76, 69, 0, 0, 0, 0, 0, 0, 0, 2))
    private static let pistolID = UUID(uuid: (82, 66, 83, 65, 77, 80, 76, 69, 0, 0, 0, 0, 0, 0, 0, 3))

    // Add only missing sample firearms and save their entire related inventory together.
    // Return the number added so Settings can explain when samples already exist.
    static func load(in context: ModelContext) throws -> Int {
        let existingIDs = Set(try context.fetch(FetchDescriptor<Firearm>()).map { $0.id })
        var added = 0

        // Build the first sample and its two ammunition histories.
        if !existingIDs.contains(recceID) {
            let firearm = Firearm(name: "Recce 16")
            firearm.id = recceID
            firearm.caliber = "5.56 NATO"
            firearm.barrelLengthInches = 16
            firearm.twistRate = "1:7"
            firearm.sightHeightInches = 2.6
            firearm.zeroRangeYards = 100
            context.insert(firearm)

            addPart("Faxon 16 in", category: "Barrel", maker: "Faxon", cost: 260, to: firearm, in: context)
            addPart("Aero Precision", category: "Upper", maker: "Aero Precision", cost: 150, to: firearm, in: context)
            addPart("Aero Precision", category: "Lower", maker: "Aero Precision", cost: 130, to: firearm, in: context)
            addPart(
                "Toolcraft", category: "Bolt Carrier Group", maker: "Toolcraft", cost: 145, to: firearm, in: context)
            addPart("Geissele SSA", category: "Trigger", maker: "Geissele", cost: 240, to: firearm, in: context)
            addPart(
                "Midwest Industries 15 in", category: "Handguard", maker: "Midwest Industries", cost: 190, to: firearm,
                in: context)
            addPart(
                "Vortex Strike Eagle 1 to 8", category: "Optic", maker: "Vortex", cost: 350, to: firearm, in: context)

            let hornady = addAmmo(
                "Hornady 75 gr BTHP Match", brand: "Hornady", weight: 75, type: "BTHP",
                price: 64, to: firearm, in: context)
            hornady.ballisticCoefficient = 0.395
            hornady.advertisedVelocityFPS = 2790
            addSession(
                daysAgo: 24, distance: 100, rounds: 10, group: 1.10,
                readings: [2771, 2785, 2779, 2768, 2790], to: hornady, in: context)
            addSession(
                daysAgo: 10, distance: 100, rounds: 10, group: 0.95,
                readings: [2780, 2776, 2788, 2783, 2771], to: hornady, in: context)

            let federal = addAmmo(
                "Federal 55 gr FMJ", brand: "Federal", weight: 55, type: "FMJ",
                price: 22, to: firearm, in: context)
            addSession(
                daysAgo: 24, distance: 100, rounds: 20, group: 2.60,
                readings: [3120, 3088, 3135, 3101, 3142], to: federal, in: context)
            addSession(
                daysAgo: 10, distance: 100, rounds: 20, group: 2.35,
                readings: [], to: federal, in: context)
            added += 1
        }

        // Keep the second rifle's parts and recorded session separate from the first rifle.
        if !existingIDs.contains(sprID) {
            let firearm = Firearm(name: "SPR 18")
            firearm.id = sprID
            firearm.caliber = ".223 Wylde"
            firearm.barrelLengthInches = 18
            firearm.twistRate = "1:8"
            firearm.sightHeightInches = 2.7
            firearm.zeroRangeYards = 100
            context.insert(firearm)

            addPart("Criterion 18 in", category: "Barrel", maker: "Criterion", cost: 310, to: firearm, in: context)
            addPart("Timney", category: "Trigger", maker: "Timney", cost: 200, to: firearm, in: context)
            addPart("Leupold Mark 5HD", category: "Optic", maker: "Leupold", cost: 1800, to: firearm, in: context)

            let ammo = addAmmo(
                "Black Hills 77 gr OTM", brand: "Black Hills", weight: 77, type: "OTM",
                price: 75, to: firearm, in: context)
            ammo.ballisticCoefficient = 0.362
            ammo.advertisedVelocityFPS = 2750
            addSession(
                daysAgo: 17, distance: 200, rounds: 10, group: 1.80,
                readings: [2742, 2751, 2748, 2739, 2756], to: ammo, in: context)
            added += 1
        }

        // Leave unspecified pistol details blank and record its fully used box of ammunition.
        if !existingIDs.contains(pistolID) {
            let firearm = Firearm(name: "Range 9")
            firearm.id = pistolID
            firearm.kind = "Pistol"
            firearm.caliber = "9mm Luger"
            firearm.barrelLengthInches = 4
            context.insert(firearm)

            let ammo = addAmmo(
                "Blazer Brass 124 gr FMJ", brand: "Blazer", weight: 124, type: "FMJ",
                price: 16, to: firearm, in: context)
            addSession(
                daysAgo: 3, distance: 15, rounds: 50, group: 3.2,
                readings: [], to: ammo, in: context)
            added += 1
        }

        if added > 0 { try context.save() }
        return added
    }

    // Delete the owning firearms normally so SwiftData cascades through parts, ammo, and sessions.
    static func eraseAll(in context: ModelContext) throws {
        for firearm in try context.fetch(FetchDescriptor<Firearm>()) {
            context.delete(firearm)
        }
        try context.save()
    }

    // Insert a part and assign its owner once; SwiftData maintains the inverse parts list.
    private static func addPart(
        _ name: String, category: String, maker: String, cost: Double,
        to firearm: Firearm, in context: ModelContext
    ) {
        let part = Part(name: name, category: category)
        part.maker = maker
        part.cost = cost
        context.insert(part)
        part.firearm = firearm
    }

    // Begin each sample purchase with 50 rounds before its sessions deduct their actual usage.
    private static func addAmmo(
        _ name: String, brand: String, weight: Double, type: String,
        price: Double, to firearm: Firearm, in context: ModelContext
    ) -> Ammo {
        let ammo = Ammo(name: name, bulletWeightGrains: weight)
        ammo.brand = brand
        ammo.bulletType = type
        ammo.pricePaid = price
        ammo.roundsPurchased = 50
        ammo.roundsOnHand = 50
        context.insert(ammo)
        ammo.firearm = firearm
        return ammo
    }

    // Place new sample sessions within the past month using local calendar days.
    // Reuse the normal count adjustment so later edits and deletions reverse these sessions correctly.
    private static func addSession(
        daysAgo: Int, distance: Double, rounds: Int, group: Double,
        readings: [Double], to ammo: Ammo, in context: ModelContext
    ) {
        let session = RangeSession(distanceYards: distance, roundsFired: rounds)
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        if let date = calendar.date(byAdding: .day, value: -daysAgo, to: today) {
            session.date = date
        }
        session.groupSizeInches = group
        session.velocities = readings
        context.insert(session)
        session.ammo = ammo
        session.applyRoundChange(from: 0)
    }
}
