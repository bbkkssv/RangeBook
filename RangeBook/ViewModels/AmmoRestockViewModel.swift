// Adds a purchase to an existing ammo record without changing its details or session history.

import Foundation
import Observation
import SwiftData

// Keep the two quick-add fields as drafts until the user saves.
@MainActor
@Observable
final class AmmoRestockViewModel {
    // The selected record supplies all product information; only the new purchase needs input.
    let ammo: Ammo
    var roundsText = ""
    var priceText = ""
    var saveError: String?

    // Start with empty purchase fields so old quantities cannot be added accidentally.
    init(ammo: Ammo) {
        self.ammo = ammo
    }

    // Accept only a positive whole number of additional rounds.
    private var rounds: Int? {
        Int(roundsText.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    // Match the full form's optional price and support the device's decimal separator.
    private var price: Double? {
        let text = priceText.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return 0 }
        let normalized = text.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
        guard let value = Double(normalized), value.isFinite, value >= 0 else { return nil }
        return value
    }

    // Check both resulting counts before adding, including numbers too large for an integer.
    var roundsError: String? {
        guard let rounds, rounds > 0 else { return "Enter a whole number of at least 1 round." }
        if ammo.roundsOnHand.addingReportingOverflow(rounds).overflow
            || ammo.roundsPurchased.addingReportingOverflow(rounds).overflow {
            return "That quantity is too large. Enter fewer rounds."
        }
        return nil
    }

    // Reject invalid prices and totals that cannot be stored as a finite number.
    var priceError: String? {
        guard let price, (ammo.pricePaid + price).isFinite else {
            return "Enter a price of 0 dollars or more, or leave blank."
        }
        return nil
    }

    // Allow saving only for a valid purchase and a record that still exists.
    var isValid: Bool {
        ammo.modelContext != nil && roundsError == nil && priceError == nil
    }

    // Show the new stock count before saving; invalid drafts do not produce a total.
    var resultingStock: Int? {
        guard roundsError == nil, let rounds else { return nil }
        return ammo.roundsOnHand + rounds
    }

    // Save all purchase totals together, keeping the same record and its existing relationships.
    func save(in context: ModelContext) -> Bool {
        saveError = nil
        guard isValid, ammo.modelContext === context, let rounds, let price else { return false }
        ammo.roundsPurchased += rounds
        ammo.roundsOnHand += rounds
        ammo.pricePaid += price
        do {
            try context.save()
            return true
        } catch {
            // Restore the old totals if storage fails and leave the draft available for retry.
            context.rollback()
            saveError = error.localizedDescription
            return false
        }
    }
}
