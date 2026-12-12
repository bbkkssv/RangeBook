// Keeps session drafts, validates recorded measurements, and saves their count changes together.

import Foundation
import Observation
import SwiftData

// Supports adding and editing historical sessions through the same form.
@MainActor
@Observable
final class SessionFormViewModel {
    // Keep typed fields separate from saved data so Cancel never changes a session.
    var date = Date()
    var location = ""
    var distanceText = ""
    var roundsFiredText = ""
    var groupSizeText = ""
    var temperatureText = ""
    var notes = ""

    // Collect validated readings one at a time while preserving duplicate values.
    var velocityText = ""
    var velocities: [Double] = []

    // Remember the owner and existing record, and display any save failure.
    var selectedFirearm: Firearm? {
        didSet {
            if selectedFirearm?.id != oldValue?.id { selectedAmmo = nil }
        }
    }
    var selectedAmmo: Ammo?
    let allowsSelection: Bool
    private let existingSession: RangeSession?
    var saveError: String?

    // Use one preference key for the last successfully saved distance.
    private static let lastDistanceKey = "lastSessionDistanceYards"

    // Prefill new sessions from the last saved distance or copy the selected session for editing.
    init(ammo: Ammo? = nil, session: RangeSession? = nil) {
        allowsSelection = ammo == nil && session == nil
        selectedFirearm = (session?.ammo ?? ammo)?.firearm
        selectedAmmo = session?.ammo ?? ammo
        existingSession = session
        if let session {
            date = session.date
            location = session.location
            distanceText = String(session.distanceYards)
            roundsFiredText = String(session.roundsFired)
            groupSizeText = session.groupSizeInches.map { String($0) } ?? ""
            velocities = session.velocities
            temperatureText = session.temperatureF.map { String($0) } ?? ""
            notes = session.notes
        } else {
            let distance = UserDefaults.standard.double(forKey: Self.lastDistanceKey)
            if (1...2000).contains(distance) { distanceText = String(distance) }
        }
    }

    // Choose the title without exposing the original saved record to the form.
    var isEditing: Bool { existingSession != nil }

    // Only offer ammunition belonging to the chosen firearm, in a predictable order.
    var availableAmmo: [Ammo] {
        selectedFirearm?.ammo.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending } ?? []
    }

    // Require an owner that still exists in storage before creating a session.
    var firearmError: String? {
        selectedFirearm?.modelContext == nil ? "Choose a firearm." : nil
    }

    // Reject missing ammunition and selections from a different firearm.
    var ammoError: String? {
        guard let ammo = selectedAmmo, ammo.modelContext != nil,
            let firearm = selectedFirearm, ammo.firearm?.id == firearm.id
        else {
            return "Choose ammo for this firearm."
        }
        return nil
    }

    // Warn without blocking a historical entry; inventory still uses the existing zero floor.
    var stockWarning: String? {
        guard let ammo = selectedAmmo, let rounds = Int(trimmed(roundsFiredText)),
            rounds > ammo.roundsOnHand
        else { return nil }
        return "This exceeds the \(ammo.roundsOnHand) rounds on hand. You can still save; stock will not go below 0."
    }

    // Encode SwiftData's saved ammo ID for AppStorage without adding a second model ID.
    var ammoSelectionID: String {
        guard let ammo = selectedAmmo,
            let data = try? JSONEncoder().encode(ammo.persistentModelID)
        else { return "" }
        return data.base64EncodedString()
    }

    // Restore only an existing matching pair, leaving deleted or unrelated choices unselected.
    func restoreSelection(firearms: [Firearm], firearmID: String, ammoID: String) {
        guard allowsSelection else { return }
        selectedFirearm = firearms.first { $0.id.uuidString == firearmID }
        guard let data = Data(base64Encoded: ammoID),
            let id = try? JSONDecoder().decode(PersistentIdentifier.self, from: data)
        else { return }
        // Look up the saved ID directly; only the visible picker needs an alphabetically sorted list.
        selectedAmmo = selectedFirearm?.ammo.first { $0.persistentModelID == id }
    }

    // DatePicker always supplies a date; reject dates later than the current time.
    var dateError: String? {
        date > Date() ? "Choose a date that is not in the future." : nil
    }

    // Require a distance in the supported range instead of accepting blank or zero.
    var distanceError: String? {
        guard let value = number(distanceText), (1...2000).contains(value) else {
            return "Enter a distance from 1 to 2000 yards."
        }
        return nil
    }

    // Require a whole number of rounds so inventory changes remain exact.
    var roundsFiredError: String? {
        guard let value = Int(trimmed(roundsFiredText)), (1...1000).contains(value) else {
            return "Enter a whole number from 1 to 1000 rounds."
        }
        return nil
    }

    // Leave group size optional and explain the allowed range for invalid text.
    var groupSizeError: String? {
        if trimmed(groupSizeText).isEmpty { return nil }
        guard let value = number(groupSizeText), (0...60).contains(value) else {
            return "Enter a group size from 0 to 60 inches, or leave blank."
        }
        return nil
    }

    // Reject invalid readings before they enter the recorded list.
    var velocityError: String? {
        if trimmed(velocityText).isEmpty { return nil }
        guard let value = number(velocityText), (300...4500).contains(value) else {
            return "Enter a reading from 300 to 4500 fps."
        }
        return nil
    }

    // Permit negative temperatures while keeping optional values inside the recorded range.
    var temperatureError: String? {
        if trimmed(temperatureText).isEmpty { return nil }
        guard let value = number(temperatureText), (-40...130).contains(value) else {
            return "Enter a temperature from -40 to 130 °F, or leave blank."
        }
        return nil
    }

    // Enable Add only for a nonempty valid reading.
    var canAddVelocity: Bool {
        !trimmed(velocityText).isEmpty && velocityError == nil
    }

    // Recalculate the live average from the draft readings.
    var averageVelocity: Double? { SessionStats.average(velocities) }

    // Require valid fields and an empty entry box so a typed reading is never silently discarded.
    var isValid: Bool {
        firearmError == nil && ammoError == nil && dateError == nil && distanceError == nil && roundsFiredError == nil
            && groupSizeError == nil && temperatureError == nil
            && trimmed(velocityText).isEmpty
    }

    // Append only validated readings and clear the entry box for the next one.
    func addVelocity() {
        guard canAddVelocity, let value = number(velocityText) else { return }
        velocities.append(value)
        velocityText = ""
    }

    // Remove selected positions in reverse order so repeated values remain independent readings.
    func removeVelocities(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            velocities.remove(at: index)
        }
    }

    // Normalize surrounding whitespace consistently for validation and storage.
    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // Accept the local decimal separator and reject nonfinite values.
    private func number(_ text: String) -> Double? {
        let normalized = trimmed(text).replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
        guard let value = Double(normalized), value.isFinite else { return nil }
        return value
    }

    // Save the session and its inventory difference in one shared-context transaction.
    func save(in context: ModelContext) -> Bool {
        guard isValid, let ammo = selectedAmmo, let distance = number(distanceText),
            let rounds = Int(trimmed(roundsFiredText))
        else { return false }
        saveError = nil
        let session = existingSession ?? RangeSession(distanceYards: distance, roundsFired: rounds)
        let oldRounds = existingSession?.roundsFired ?? 0
        session.date = date
        session.location = trimmed(location)
        session.distanceYards = distance
        session.roundsFired = rounds
        session.groupSizeInches = number(groupSizeText)
        session.velocities = velocities
        session.temperatureF = number(temperatureText)
        session.notes = trimmed(notes)
        if existingSession == nil {
            context.insert(session)
            session.ammo = ammo
        }
        session.applyRoundChange(from: oldRounds)
        do {
            try context.save()
            UserDefaults.standard.set(distance, forKey: Self.lastDistanceKey)
            return true
        } catch {
            // Restore both the session and inventory while preserving the editable draft.
            context.rollback()
            saveError = error.localizedDescription
            return false
        }
    }
}
