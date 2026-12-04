// Shows the fields, validation messages, and actions for adding or editing a firearm.

import PhotosUI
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

    // The system picker supplies one image without granting access to the whole library.
    @State private var selectedPhoto: PhotosPickerItem?

    // Start with blank drafts for adding, or copy the selected firearm's values for editing.
    init(firearm: Firearm? = nil) {
        _viewModel = State(initialValue: FirearmFormViewModel(firearm: firearm))
    }

    // Arrange the fields, feedback, and navigation actions for this screen.
    var body: some View {
        // Group the inputs into scrollable sections so every field is reachable.
        Form {
            // Preview the draft image and keep photo actions above the identifying fields.
            Section("Photo") {
                if let data = viewModel.photoData, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFit()
                        .frame(maxHeight: 220).accessibilityLabel("Selected firearm photo")
                }
                PhotosPicker(
                    viewModel.photoData == nil ? "Add Photo" : "Change Photo",
                    selection: $selectedPhoto, matching: .images
                )
                .disabled(viewModel.isLoadingPhoto)
                if viewModel.photoData != nil {
                    Button("Remove Photo", role: .destructive) {
                        selectedPhoto = nil
                        viewModel.photoData = nil
                        viewModel.photoError = nil
                    }
                    .foregroundStyle(Theme.error)
                    .disabled(viewModel.isLoadingPhoto)
                }
                if viewModel.isLoadingPhoto { ProgressView("Preparing photo…") }
                if let error = viewModel.photoError {
                    Text(error).font(.caption).foregroundStyle(Theme.error)
                }
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)
            // Collect the required name and caliber along with the identifying details.
            Section("Basics") {
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Name (required)").font(.subheadline)
                    TextField("", text: $viewModel.name, axis: .vertical)
                        .accessibilityLabel("Name (required)")
                        .frame(minHeight: Theme.minimumTap)
                }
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
                    // A large bordered menu gives the choice a visible, full-size touch target.
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .foregroundStyle(Theme.text)
                    // Menu pickers keep a roughly 34-point native button inside a larger frame.
                    .scaleEffect(x: 1, y: Theme.minimumTap / 34)
                    .frame(minHeight: Theme.minimumTap)
                    .contentShape(Rectangle())
                } else {
                    Picker("Kind", selection: $viewModel.kind) {
                        Text("Rifle").tag("Rifle")
                        Text("Pistol").tag("Pistol")
                    }
                    .pickerStyle(.segmented)
                    // The native segments are 32 points tall; enlarge their actual touch area to 44.
                    .scaleEffect(x: 1, y: Theme.minimumTap / 32)
                    .frame(minHeight: Theme.minimumTap)
                }
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Caliber (required)").font(.subheadline)
                    TextField("", text: $viewModel.caliber, axis: .vertical)
                        .accessibilityLabel("Caliber (required)")
                        .frame(minHeight: Theme.minimumTap)
                }
                if let error = viewModel.caliberError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(Theme.error)
                }
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Manufacturer (optional)").font(.subheadline)
                    TextField("", text: $viewModel.manufacturer, axis: .vertical)
                        .accessibilityLabel("Manufacturer (optional)")
                        .frame(minHeight: Theme.minimumTap)
                }
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Model (optional)").font(.subheadline)
                    TextField("", text: $viewModel.modelName, axis: .vertical)
                        .accessibilityLabel("Model (optional)")
                        .frame(minHeight: Theme.minimumTap)
                }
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
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Twist rate (optional, e.g. 1:7)").font(.subheadline)
                    TextField("", text: $viewModel.twistRate, axis: .vertical)
                        .accessibilityLabel("Twist rate (optional, e.g. 1:7)")
                        .frame(minHeight: Theme.minimumTap)
                }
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
        // Cancel pending image loading automatically when the sheet closes or selection changes.
        .task(id: selectedPhoto) {
            if let selectedPhoto { await viewModel.loadPhoto(selectedPhoto) }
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
