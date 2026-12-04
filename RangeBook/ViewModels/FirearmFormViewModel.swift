// Keeps add and edit drafts, validates them, and saves a new or existing firearm.

import Foundation
import PhotosUI
import SwiftUI
import ImageIO
import UIKit
import Observation
import SwiftData

// Manages draft values and validation so the view can focus on showing the form.
@MainActor
@Observable
final class FirearmFormViewModel {
    // Keep identifying details separate from SwiftData until the user saves.
    var name = ""
    var kind = "Rifle"
    var caliber = ""
    var manufacturer = ""
    var modelName = ""
    var notes = ""

    // Keep number entries as text so blank or unfinished values can be edited normally.
    var barrelLengthText = ""
    var twistRate = ""
    var sightHeightText = ""
    var zeroRangeText = ""

    // Keep photo edits in the draft so Cancel preserves the saved image.
    var photoData: Data?
    var isLoadingPhoto = false
    var photoError: String?

    // Hold a save failure message so the form can explain what went wrong.
    var saveError: String?

    // Keep the original record for edits; nil means this form is adding a new firearm.
    private let existingFirearm: Firearm?

    // Copy saved values into drafts so typing or cancelling never changes the original.
    init(firearm: Firearm? = nil) {
        existingFirearm = firearm
        guard let firearm else { return }
        name = firearm.name
        kind = firearm.kind
        caliber = firearm.caliber
        manufacturer = firearm.manufacturer
        modelName = firearm.modelName
        notes = firearm.notes
        // Treat empty or unreadable legacy image data as no photo, matching the list and header.
        if let data = firearm.photoData, UIImage(data: data) != nil {
            photoData = data
        }
        barrelLengthText = firearm.barrelLengthInches.map { String($0) } ?? ""
        twistRate = firearm.twistRate
        sightHeightText = firearm.sightHeightInches.map { String($0) } ?? ""
        zeroRangeText = firearm.zeroRangeYards.map { String($0) } ?? ""
    }

    // Let the shared form choose its title without exposing the original record.
    var isEditing: Bool {
        existingFirearm != nil
    }

    // Require a name with visible characters so blank records cannot be added.
    var nameError: String? {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Enter a name that is not just spaces." : nil
    }

    // Require a caliber with visible characters so each new record is identified.
    var caliberError: String? {
        caliber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Enter a caliber that is not just spaces." : nil
    }

    // Allow an empty barrel length, but explain the allowed range for invalid entries.
    var barrelLengthError: String? {
        numberError(barrelLengthText, range: 2...36, message: "Enter a number from 2 to 36 inches.")
    }

    // Allow an empty sight height, but explain the allowed range for invalid entries.
    var sightHeightError: String? {
        numberError(sightHeightText, range: 0.5...4, message: "Enter a number from 0.5 to 4 inches.")
    }

    // Allow an empty zero range, but explain the allowed range for invalid entries.
    var zeroRangeError: String? {
        numberError(zeroRangeText, range: 10...600, message: "Enter a number from 10 to 600 yards.")
    }

    // Enable Save only when all fields pass and the kind is one of the two choices.
    var isValid: Bool {
        !isLoadingPhoto && nameError == nil && caliberError == nil
            && barrelLengthError == nil && sightHeightError == nil && zeroRangeError == nil
            && (kind == "Rifle" || kind == "Pistol")
    }

    // Convert a trimmed entry using the device's decimal separator; blank text becomes nil.
    private func number(from text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = trimmed.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
        return Double(normalized)
    }

    // Accept blank optional fields and reject nonnumbers, infinity, and values outside the range.
    private func numberError(_ text: String, range: ClosedRange<Double>, message: String) -> String? {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        guard let value = number(from: text), value.isFinite, range.contains(value) else {
            return message
        }
        return nil
    }

    // Read the selected image, correct its orientation, and keep a JPEG at most 1024 pixels long.
    func loadPhoto(_ item: PhotosPickerItem) async {
        isLoadingPhoto = true
        photoError = nil
        defer { isLoadingPhoto = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                photoError = "This photo could not be opened. Try another image."
                return
            }
            try Task.checkCancellation()
            // Decode directly at the smaller size instead of expanding a full-resolution photo.
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 1024
            ]
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
                  let jpeg = UIImage(cgImage: image).jpegData(compressionQuality: 0.8) else {
                photoError = "This photo could not be converted. Try another image."
                return
            }
            try Task.checkCancellation()
            photoData = jpeg
        } catch is CancellationError {
            // Closing the sheet should discard unfinished work without an error message.
        } catch {
            photoError = "Could not load the photo. Please try again."
        }
    }

    // Save validated drafts through the view's context and report whether the form can close.
    func save(in context: ModelContext) -> Bool {
        guard isValid else { return false }
        saveError = nil

        // Reuse the existing object when editing so its ID, date, and count stay intact.
        let firearm = existingFirearm ?? Firearm(name: "")
        firearm.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        firearm.manufacturer = manufacturer.trimmingCharacters(in: .whitespacesAndNewlines)
        firearm.modelName = modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        firearm.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        firearm.photoData = photoData

        // Convert the valid number drafts only when copying them into the saved record.
        firearm.kind = kind
        firearm.caliber = caliber.trimmingCharacters(in: .whitespacesAndNewlines)
        firearm.barrelLengthInches = number(from: barrelLengthText)
        firearm.twistRate = twistRate.trimmingCharacters(in: .whitespacesAndNewlines)
        firearm.sightHeightInches = number(from: sightHeightText)
        firearm.zeroRangeYards = number(from: zeroRangeText)
        // Only a brand-new record needs insertion; edits are already tracked by SwiftData.
        if existingFirearm == nil {
            context.insert(firearm)
        }

        do {
            try context.save()
            return true
        } catch {
            // Undo the failed storage change while keeping the draft available for a retry.
            if existingFirearm == nil {
                context.delete(firearm)
            } else {
                context.rollback()
            }
            saveError = error.localizedDescription
            return false
        }
    }
}
