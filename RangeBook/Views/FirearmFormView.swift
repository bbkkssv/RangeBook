// Shows the fields, validation messages, and actions for adding or editing a firearm.

import SwiftData
import SwiftUI

// Presents an editable draft and closes only when the user cancels or saving succeeds.
struct FirearmFormView: View {
    // Use stacked controls at accessibility sizes so labels stay readable.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Read the shared storage context and the action that closes this sheet.
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // Keep the draft alive while SwiftUI updates the form on screen.
    @State private var viewModel: FirearmFormViewModel

    // Open the optional catalog without changing the draft until a row is selected.
    @State private var isShowingPresets = false

    // Start with blank drafts for adding, or copy the selected firearm's values for editing.
    init(firearm: Firearm? = nil) {
        _viewModel = State(initialValue: FirearmFormViewModel(firearm: firearm))
    }

    // Arrange the fields, feedback, and navigation actions for this screen.
    var body: some View {
        // Group the inputs into scrollable sections so every field is reachable.
        Form {
            // Offer templates only for new firearms and only when the bundled catalog is available.
            if !viewModel.isEditing && !FirearmPresetStore.presets.isEmpty {
                Section("Start from a Preset") {
                    Button("Choose a Preset") { isShowingPresets = true }
                        .frame(minHeight: Theme.minimumTap)
                    Text("Preset specs are unverified. Check them against your firearm.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)
            }
            // Collect the required name and caliber along with the identifying details.
            Section("Basics") {
                LabeledTextField(title: "Name (required)", text: $viewModel.name)
                if let error = viewModel.nameError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(Theme.error)
                }
                // Let the same choices expand into a menu at the largest text sizes.
                if dynamicTypeSize.isAccessibilitySize {
                    Picker("Kind", selection: $viewModel.kind) {
                        Text("Rifle").tag("Rifle")
                        Text("Pistol").tag("Pistol")
                    }
                    .pickerStyle(.menu)
                    // Use the native large bordered style to make this menu easy to find.
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .foregroundStyle(Theme.text)
                    .frame(minHeight: Theme.minimumTap)
                    .contentShape(Rectangle())
                } else {
                    Picker("Kind", selection: $viewModel.kind) {
                        Text("Rifle").tag("Rifle")
                        Text("Pistol").tag("Pistol")
                    }
                    .pickerStyle(.segmented)
                    // Let the system size this control without stretching its text or symbols.
                    .controlSize(.large)
                    .frame(minHeight: Theme.minimumTap)
                }
                LabeledTextField(title: "Caliber (required)", text: $viewModel.caliber)
                if let error = viewModel.caliberError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(Theme.error)
                }
                LabeledTextField(title: "Manufacturer (optional)", text: $viewModel.manufacturer)
                LabeledTextField(title: "Model (optional)", text: $viewModel.modelName)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Keep optional measurements together and explain invalid entries below each field.
            Section("Barrel and Optic") {
                LabeledNumberField(
                    title: "Barrel length (inches)",
                    error: viewModel.barrelLengthError,
                    text: $viewModel.barrelLengthText
                )
                LabeledTextField(title: "Twist rate (optional, e.g. 1:7)", text: $viewModel.twistRate)
                LabeledNumberField(
                    title: "Sight height (inches)",
                    error: viewModel.sightHeightError,
                    text: $viewModel.sightHeightText
                )
                LabeledNumberField(
                    title: "Zero range (yards)",
                    error: viewModel.zeroRangeError,
                    text: $viewModel.zeroRangeText
                )
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Allow extra information without making notes required.
            Section("Notes") {
                LabeledTextField(title: "Notes (optional)", text: $viewModel.notes, minimumLines: 3)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            if let saveError = viewModel.saveError {
                // Explain a failed save while keeping the draft available to retry.
                Section("Could Not Save") {
                    Text(saveError)
                        .foregroundStyle(Theme.error)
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
        .navigationTitle(viewModel.isEditing ? "Edit Firearm" : "New Firearm")
        .navigationBarTitleDisplayMode(.inline)
        // Selecting a preset closes only the chooser; the user still reviews and saves the firearm.
        .sheet(isPresented: $isShowingPresets) {
            FirearmPresetPickerView(presets: FirearmPresetStore.presets) { preset in
                viewModel.apply(preset)
            }
        }
        // Let the user discard the draft or save it after every validation check passes.
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
                .fixedSize(horizontal: true, vertical: false)
                .buttonStyle(.plain)
                .frame(minWidth: Theme.minimumTap, minHeight: Theme.minimumTap)
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    if viewModel.save(in: modelContext) {
                        dismiss()
                    }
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
