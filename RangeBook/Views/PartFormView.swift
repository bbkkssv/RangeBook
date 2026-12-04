// Shows the shared add and edit form for a firearm's parts.

import SwiftData
import SwiftUI

// Presents part drafts and closes only after cancellation or a successful save.
struct PartFormView: View {
    // Use stacked controls at accessibility sizes so labels stay readable.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Use the app's shared storage and the sheet's dismissal action.
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // Keep drafts alive while SwiftUI refreshes validation and form controls.
    @State private var viewModel: PartFormViewModel

    // Start with defaults for a new part or copy an existing part into editable drafts.
    init(firearm: Firearm, part: Part? = nil) {
        _viewModel = State(initialValue: PartFormViewModel(firearm: firearm, part: part))
    }

    // Arrange the part's details, validation messages, and save actions.
    var body: some View {
        // Keep the fields in a scrollable form so they remain accessible with the keyboard open.
        Form {
            // Identify the part and choose from the single category list in the model.
            Section("Part") {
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
                Picker("Category", selection: $viewModel.category) {
                    ForEach(Part.categories, id: \.name) { category in
                        Label(category.name, systemImage: category.symbol)
                            .tag(category.name)
                    }
                }
                // Keep the field label visible even when the entered value scrolls.
                VStack(alignment: .leading, spacing: Theme.compact) {
                    Text("Maker (optional)").font(.subheadline)
                    TextField("", text: $viewModel.maker, axis: .vertical)
                        .accessibilityLabel("Maker (optional)")
                        .frame(minHeight: Theme.minimumTap)
                }
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Record optional cost and installation date without changing the saved part yet.
            Section("Cost and Installation") {
                LabeledNumberField(
                    title: "Cost (dollars)",
                    error: viewModel.costError,
                    text: $viewModel.costText
                )
                // Put the date label above its control so larger text has room.
                VStack(alignment: .leading, spacing: Theme.small) {
                    Text("Installed on")
                    DatePicker("Installed on", selection: $viewModel.installedOn, displayedComponents: .date)
                        .labelsHidden()
                        // Enlarge the compact native date button itself, not just its surrounding row.
                        .scaleEffect(x: 1, y: Theme.minimumTap / 34.7)
                        .frame(minHeight: Theme.minimumTap)
                }
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Allow longer notes to wrap without making them required.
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
                // Explain storage problems while leaving the draft available to retry.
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
        .navigationTitle(viewModel.isEditing ? "Edit Part" : "New Part")
        .navigationBarTitleDisplayMode(.inline)
        // Cancel discards drafts; Save is available only after every validation check passes.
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
