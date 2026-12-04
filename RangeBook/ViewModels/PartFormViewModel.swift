// Keeps part drafts separate from saved records and validates them before saving.

import Foundation
import Observation
import SwiftData

// Supports adding and editing with the same fields, checks, and save operation.
@MainActor
@Observable
final class PartFormViewModel {
    // Hold editable drafts so Cancel leaves the saved part unchanged.
    var name = ""
    var category = "Other"
    var maker = ""
    var costText = ""
    var installedOn = Date()
    var notes = ""

    // Remember the owning firearm and, for edits, the part to update without duplicating it.
    private let firearm: Firearm
    private let existingPart: Part?

    // Keep save failures available for the form to display.
    var saveError: String?

    // Copy existing values for editing, or keep the default drafts when adding.
    init(firearm: Firearm, part: Part? = nil) {
        self.firearm = firearm
        existingPart = part
        guard let part else { return }
        name = part.name
        category = part.category
        maker = part.maker
        costText = part.cost.map { String($0) } ?? ""
        installedOn = part.installedOn
        notes = part.notes
    }

    // Tell the shared form which title to show.
    var isEditing: Bool {
        existingPart != nil
    }

    // Require visible text so an empty or spaces-only name cannot be saved.
    var nameError: String? {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Enter a name that is not just spaces." : nil
    }

    // Leave blank costs optional and explain the permitted range for invalid entries.
    var costError: String? {
        guard !costText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        guard let cost = parsedCost, cost.isFinite, (0...100_000).contains(cost) else {
            return "Enter a number from 0 to 100,000 dollars."
        }
        return nil
    }

    // Enable Save only when the required name, optional cost, and category are valid.
    var isValid: Bool {
        nameError == nil && costError == nil && Part.categories.contains { $0.name == category }
    }

    // Convert the text using the device's decimal separator, keeping blank costs as nil.
    private var parsedCost: Double? {
        let trimmed = costText.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = trimmed.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
        return Double(normalized)
    }

    // Save through the view's context, inserting only new parts and preserving edits in place.
    func save(in context: ModelContext) -> Bool {
        guard isValid else { return false }
        saveError = nil

        let part = existingPart ?? Part(name: "")
        part.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        part.category = category
        part.maker = maker.trimmingCharacters(in: .whitespacesAndNewlines)
        part.cost = parsedCost
        part.installedOn = installedOn
        part.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        // Linking a new part updates the inverse parts relationship on its firearm.
        if existingPart == nil {
            context.insert(part)
            part.firearm = firearm
        }

        do {
            try context.save()
            return true
        } catch {
            // Restore storage and relationships after failure, while keeping drafts for retry.
            context.rollback()
            saveError = error.localizedDescription
            return false
        }
    }
}
