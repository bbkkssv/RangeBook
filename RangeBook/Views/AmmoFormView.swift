// Presents one shared form for adding and editing purchased ammunition.

import SwiftData
import SwiftUI

// Shows draft fields and validation while leaving saved records unchanged until Save.
struct AmmoFormView: View {
    // Use stacked controls at accessibility sizes so labels stay readable.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Use the same storage as the firearm screen and close this sheet after saving.
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // Preserve the draft model as field edits cause SwiftUI to refresh the form.
    @State private var viewModel: AmmoFormViewModel

    // Start a new draft or copy an existing ammunition record for editing.
    init(firearm: Firearm, ammo: Ammo? = nil) {
        _viewModel = State(initialValue: AmmoFormViewModel(firearm: firearm, ammo: ammo))
    }

    // Arrange identification, packaging references, purchase information, and notes.
    var body: some View {
        // Keep all fields scrollable when the keyboard is visible.
        Form {
            // Identify the purchased product and its lot without requiring optional text.
            Section("Ammo") {
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Name (required)").font(.subheadline)
                    TextField("", text: $viewModel.name, axis: .vertical)
                        .accessibilityLabel("Name (required)")
                        .frame(minHeight: Theme.minimumTap)
                }
                if let error = viewModel.nameError {
                    Text(error).font(.caption).foregroundStyle(Theme.error)
                }
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Brand (optional)").font(.subheadline)
                    TextField("", text: $viewModel.brand, axis: .vertical)
                        .accessibilityLabel("Brand (optional)")
                        .frame(minHeight: Theme.minimumTap)
                }
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Bullet type (optional)").font(.subheadline)
                    TextField("", text: $viewModel.bulletType, axis: .vertical)
                        .accessibilityLabel("Bullet type (optional)")
                        .frame(minHeight: Theme.minimumTap)
                }
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Lot number (optional)").font(.subheadline)
                    TextField("", text: $viewModel.lotNumber, axis: .vertical)
                        .accessibilityLabel("Lot number (optional)")
                        .frame(minHeight: Theme.minimumTap)
                }
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Record packaging specifications as printed on the ammunition package.
            Section("Ballistics") {
                LabeledNumberField(
                    title: "Bullet weight (grains)", error: viewModel.bulletWeightError,
                    text: $viewModel.bulletWeightText, placeholder: "Required")
                LabeledNumberField(
                    title: "Ballistic coefficient (G1)", error: viewModel.ballisticCoefficientError,
                    text: $viewModel.ballisticCoefficientText)
                LabeledNumberField(
                    title: "Advertised velocity (fps)", error: viewModel.advertisedVelocityError,
                    text: $viewModel.advertisedVelocityText)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Record the purchase price and whole-round inventory counts.
            Section("Purchase") {
                LabeledNumberField(
                    title: "Price paid (dollars)", error: viewModel.pricePaidError,
                    text: $viewModel.pricePaidText)
                LabeledNumberField(
                    title: "Rounds purchased", error: viewModel.roundsPurchasedError,
                    text: $viewModel.roundsPurchasedText, placeholder: "Required")
                LabeledNumberField(
                    title: "Rounds on hand", error: viewModel.roundsOnHandError,
                    text: $viewModel.roundsOnHandText, placeholder: "Required")
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Give optional personal notes enough room to wrap.
            Section("Notes") {
                // Keep the field label visible above text that can grow onto another line.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Notes (optional)").font(.subheadline)
                    TextField("", text: $viewModel.notes, axis: .vertical)
                        .lineLimit(3...)
                        .accessibilityLabel("Notes (optional)")
                        .frame(minHeight: Theme.minimumTap)
                }
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            if let error = viewModel.saveError {
                // Keep failed drafts visible so a storage error does not lose the user's work.
                Section("Could Not Save") {
                    Text(error).foregroundStyle(Theme.error)
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .foregroundStyle(Theme.text)
        .tint(Theme.brass)
        .monospacedDigit()
        .environment(\.defaultMinListRowHeight, Theme.minimumTap)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        .navigationTitle(viewModel.isEditing ? "Edit Ammo" : "New Ammo")
        .navigationBarTitleDisplayMode(.inline)
        // Cancel discards the draft; Save is enabled only after every check passes.
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
                    .fixedSize(horizontal: true, vertical: false)
                    .buttonStyle(.plain)
                    .frame(minWidth: Theme.minimumTap, minHeight: Theme.minimumTap)
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    if viewModel.save(in: modelContext) { dismiss() }
                }
                .disabled(!viewModel.isValid)
                .foregroundStyle(viewModel.isValid ? Theme.brass : Theme.secondaryText)
                .fixedSize(horizontal: true, vertical: false)
                .buttonStyle(.plain)
                .frame(minWidth: Theme.minimumTap, minHeight: Theme.minimumTap)
            }
            .sharedBackgroundVisibility(.hidden)
        }
    }
}
