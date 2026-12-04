// Keeps ammo form drafts separate from saved records and validates purchase information.

import Foundation
import Observation
import SwiftData

// Shares the same validation and save operation between adding and editing.
@MainActor
@Observable
final class AmmoFormViewModel {
    // Store text drafts so incomplete input does not change saved data.
    var name = ""
    var brand = ""
    var bulletType = ""
    var lotNumber = ""
    var bulletWeightText = ""
    var ballisticCoefficientText = ""
    var advertisedVelocityText = ""
    var pricePaidText = ""
    var roundsPurchasedText = "0"
    var roundsOnHandText = "0"
    var notes = ""

    // Remember the parent and existing record so edits never create duplicates.
    private let firearm: Firearm
    private let existingAmmo: Ammo?
    var saveError: String?

    // Copy saved values for editing; new records begin with empty optional fields.
    init(firearm: Firearm, ammo: Ammo? = nil) {
        self.firearm = firearm
        existingAmmo = ammo
        guard let ammo else { return }
        name = ammo.name
        brand = ammo.brand
        bulletType = ammo.bulletType
        lotNumber = ammo.lotNumber
        bulletWeightText = String(ammo.bulletWeightGrains)
        ballisticCoefficientText = ammo.ballisticCoefficient.map { String($0) } ?? ""
        advertisedVelocityText = ammo.advertisedVelocityFPS.map { String($0) } ?? ""
        pricePaidText = ammo.pricePaid == 0 ? "" : String(ammo.pricePaid)
        roundsPurchasedText = String(ammo.roundsPurchased)
        roundsOnHandText = String(ammo.roundsOnHand)
        notes = ammo.notes
    }

    // Choose the form title based on whether a saved record is being edited.
    var isEditing: Bool { existingAmmo != nil }

    // Require visible text rather than accepting a spaces-only name.
    var nameError: String? {
        trimmed(name).isEmpty ? "Enter a name that is not just spaces." : nil
    }

    // Require a finite bullet weight within the supported record range.
    var bulletWeightError: String? {
        guard let value = number(bulletWeightText), (20...800).contains(value) else {
            return "Enter a bullet weight from 20 to 800 grains."
        }
        return nil
    }

    // Accept an empty BC, but explain its range when a supplied value is invalid.
    var ballisticCoefficientError: String? {
        if trimmed(ballisticCoefficientText).isEmpty { return nil }
        guard let value = number(ballisticCoefficientText), (0.05...1.2).contains(value) else {
            return "Enter a G1 BC from 0.05 to 1.2, or leave blank."
        }
        return nil
    }

    // Treat advertised velocity as an optional packaging reference.
    var advertisedVelocityError: String? {
        if trimmed(advertisedVelocityText).isEmpty { return nil }
        guard let value = number(advertisedVelocityText), (300...4500).contains(value) else {
            return "Enter a velocity from 300 to 4500 fps, or leave blank."
        }
        return nil
    }

    // Leave price optional while rejecting negative and nonnumeric entries.
    var pricePaidError: String? {
        if trimmed(pricePaidText).isEmpty { return nil }
        guard let value = number(pricePaidText), value >= 0 else {
            return "Enter a price of 0 dollars or more, or leave blank."
        }
        return nil
    }

    // Require whole purchase counts and at least one round when a price is recorded.
    var roundsPurchasedError: String? {
        guard let value = Int(trimmed(roundsPurchasedText)), value >= 0 else {
            return "Enter a whole number of 0 rounds or more."
        }
        if (number(pricePaidText) ?? 0) > 0 && value == 0 {
            return "Enter at least 1 round when price paid is above 0."
        }
        return nil
    }

    // Track remaining stock as a nonnegative whole number.
    var roundsOnHandError: String? {
        guard let value = Int(trimmed(roundsOnHandText)), value >= 0 else {
            return "Enter a whole number of 0 rounds or more."
        }
        return nil
    }

    // Allow saving only when every field check passes.
    var isValid: Bool {
        nameError == nil && bulletWeightError == nil && ballisticCoefficientError == nil
            && advertisedVelocityError == nil && pricePaidError == nil
            && roundsPurchasedError == nil && roundsOnHandError == nil
    }

    // Remove surrounding whitespace consistently for validation and saved text.
    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // Accept the device decimal separator and reject infinity or other nonfinite values.
    private func number(_ text: String) -> Double? {
        let normalized = trimmed(text).replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
        guard let value = Double(normalized), value.isFinite else { return nil }
        return value
    }

    // Insert a new record or update the existing one through the view's shared context.
    func save(in context: ModelContext) -> Bool {
        guard isValid, let weight = number(bulletWeightText),
              let purchased = Int(trimmed(roundsPurchasedText)),
              let onHand = Int(trimmed(roundsOnHandText)) else { return false }
        saveError = nil
        let ammo = existingAmmo ?? Ammo(name: "", bulletWeightGrains: weight)
        ammo.name = trimmed(name)
        ammo.brand = trimmed(brand)
        ammo.bulletType = trimmed(bulletType)
        ammo.lotNumber = trimmed(lotNumber)
        ammo.bulletWeightGrains = weight
        ammo.ballisticCoefficient = number(ballisticCoefficientText)
        ammo.advertisedVelocityFPS = number(advertisedVelocityText)
        ammo.pricePaid = number(pricePaidText) ?? 0
        ammo.roundsPurchased = purchased
        ammo.roundsOnHand = onHand
        ammo.notes = trimmed(notes)

        // Setting the owner also updates the firearm's inverse ammo collection.
        if existingAmmo == nil {
            context.insert(ammo)
            ammo.firearm = firearm
        }
        do {
            try context.save()
            return true
        } catch {
            // Restore saved storage after failure and keep drafts available for retry.
            context.rollback()
            saveError = error.localizedDescription
            return false
        }
    }
}
