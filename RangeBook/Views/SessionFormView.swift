// Presents the shared session form, reading entry list, and validation feedback.

import SwiftData
import SwiftUI

// Edits a draft session and closes only after cancellation or a successful save.
struct SessionFormView: View {
    // Use the shared storage context and the sheet's dismissal action.
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // Keep draft fields and readings alive during view updates.
    @State private var viewModel: SessionFormViewModel

    // Keep picker choices live and remember only the last successfully saved pair.
    @Query(sort: \Firearm.name) private var firearms: [Firearm]
    @AppStorage("lastSessionFirearmID") private var lastFirearmID = ""
    @AppStorage("lastSessionAmmoID") private var lastAmmoID = ""
    @State private var restoredSelection = false

    // Start a new session or copy an existing one into editable drafts.
    init(ammo: Ammo? = nil, session: RangeSession? = nil) {
        _viewModel = State(initialValue: SessionFormViewModel(ammo: ammo, session: session))
    }

    // Arrange history, measurements, readings, and notes with their validation messages.
    var body: some View {
        // Let every field remain reachable while the keyboard is open.
        Form {
            if viewModel.allowsSelection || viewModel.isEditing {
                // Choose ownership for new Range entries; existing history cannot be reassigned.
                Section("What are you shooting?") {
                    if viewModel.isEditing {
                        LabeledContent("Firearm", value: viewModel.selectedFirearm?.name ?? "Unavailable")
                        LabeledContent("Ammo", value: viewModel.selectedAmmo?.name ?? "Unavailable")
                    } else {
                        // Return from the chooser as soon as a firearm is tapped.
                        NavigationLink {
                            SessionFirearmSelectionView(firearms: firearms, selection: $viewModel.selectedFirearm)
                        } label: {
                            LabeledContent("Firearm", value: viewModel.selectedFirearm?.name ?? "Choose a firearm")
                        }
                        if let error = viewModel.firearmError {
                            Text(error).font(.caption).foregroundStyle(Theme.error)
                        }
                        Picker("Ammo", selection: $viewModel.selectedAmmo) {
                            Text("Choose ammo").tag(nil as Ammo?)
                            ForEach(viewModel.availableAmmo) { ammo in
                                // Keep stock and its shared warning visible with each ammo choice.
                                VStack(alignment: .leading, spacing: Theme.compact) {
                                    // Override the picker's single-line default so full names remain readable.
                                    Text(ammo.name)
                                        .lineLimit(nil)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text("\(ammo.roundsOnHand) rounds on hand").font(.subheadline)
                                    LowStockBadge(roundsOnHand: ammo.roundsOnHand)
                                }
                                .tag(Optional(ammo))
                                .listRowBackground(Theme.surface)
                            }
                        }
                        .pickerStyle(.navigationLink)
                        .disabled(viewModel.selectedFirearm == nil)
                        if let error = viewModel.ammoError {
                            Text(error).font(.caption).foregroundStyle(Theme.error)
                        }
                    }
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)
            }
            // Record when and where the session occurred.
            Section("Session") {
                // Put the date label above its control so larger text has room.
                VStack(alignment: .leading, spacing: Theme.small) {
                    Text("Date")
                    DatePicker("Date", selection: $viewModel.date, displayedComponents: .date)
                        .labelsHidden()
                        // Let the system size this control without stretching its text or symbols.
                        .controlSize(.large)
                        .frame(minHeight: Theme.minimumTap)
                }
                if let error = viewModel.dateError {
                    Text(error).font(.caption).foregroundStyle(Theme.error)
                }
                LabeledTextField(title: "Location (optional)", text: $viewModel.location)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Keep required distance and rounds with the optional measured group.
            Section("Shooting") {
                LabeledNumberField(
                    title: "Distance (yards)", error: viewModel.distanceError,
                    text: $viewModel.distanceText, placeholder: "Required")
                LabeledNumberField(
                    title: "Rounds fired", error: viewModel.roundsFiredError,
                    text: $viewModel.roundsFiredText, placeholder: "Required")
                if let warning = viewModel.stockWarning {
                    Text(warning).font(.caption).foregroundStyle(Theme.secondaryText)
                }
                LabeledNumberField(
                    title: "Group size (inches)", error: viewModel.groupSizeError,
                    text: $viewModel.groupSizeText)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Validate each reading before adding it, and allow swipe removal of draft readings.
            Section("Velocities") {
                LabeledNumberField(
                    title: "Velocity reading (fps)", error: viewModel.velocityError,
                    text: $viewModel.velocityText)
                Button("Add Reading", systemImage: "plus") { viewModel.addVelocity() }
                    .disabled(!viewModel.canAddVelocity)
                if viewModel.canAddVelocity {
                    Text("Tap Add Reading to include this value, or clear it before saving.")
                        .font(.caption).foregroundStyle(Theme.secondaryText)
                }
                Text("\(viewModel.velocities.count) \(viewModel.velocities.count == 1 ? "reading" : "readings")")
                if let average = viewModel.averageVelocity {
                    Text("Average: \(average, format: .number.precision(.fractionLength(0))) fps")
                }
                // These stateless rows use positions so identical readings remain separate entries.
                ForEach(viewModel.velocities.indices, id: \.self) { index in
                    LabeledContent("Reading \(index + 1)") {
                        Text("\(viewModel.velocities[index], format: .number) fps")
                    }
                }
                .onDelete { viewModel.removeVelocities(at: $0) }
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Allow a signed temperature without requiring conditions for every session.
            Section("Conditions") {
                LabeledNumberField(
                    title: "Temperature (°F)", error: viewModel.temperatureError,
                    text: $viewModel.temperatureText, keyboardType: .numbersAndPunctuation)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            // Keep longer optional notes readable as they wrap.
            Section("Notes") {
                LabeledTextField(title: "Notes (optional)", text: $viewModel.notes, minimumLines: 3)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)
            if let error = viewModel.saveError {
                // Explain storage problems without discarding the draft.
                Section("Could Not Save") { Text(error).foregroundStyle(Theme.error) }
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
        .navigationTitle(viewModel.isEditing ? "Edit Session" : "New Session")
        .navigationBarTitleDisplayMode(.inline)
        // Restore once per sheet so changing a picker is never overwritten during typing.
        .onAppear {
            if !restoredSelection {
                viewModel.restoreSelection(firearms: firearms, firearmID: lastFirearmID, ammoID: lastAmmoID)
                restoredSelection = true
            }
        }
        // Save only a valid complete draft; cancellation leaves all counts unchanged.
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
                    if viewModel.save(in: modelContext) {
                        lastFirearmID = viewModel.selectedFirearm?.id.uuidString ?? ""
                        lastAmmoID = viewModel.ammoSelectionID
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

// Lets a tap choose a firearm and return to the draft without closing the entire session form.
private struct SessionFirearmSelectionView: View {
    // This dismiss action belongs to the pushed chooser, not the session sheet.
    @Environment(\.dismiss) private var dismiss
    let firearms: [Firearm]
    @Binding var selection: Firearm?

    // Keep choices readable, with a full-width tap target and a visible current selection.
    var body: some View {
        List {
            Button {
                selection = nil
                dismiss()
            } label: {
                Text("Choose a firearm")
                    .frame(maxWidth: .infinity, minHeight: Theme.minimumTap, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .listRowBackground(Theme.surface)
            .accessibilityAddTraits(selection == nil ? .isSelected : [])

            ForEach(firearms) { firearm in
                Button {
                    selection = firearm
                    dismiss()
                } label: {
                    HStack {
                        Text(firearm.name)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        if selection?.id == firearm.id {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Theme.brass)
                                .accessibilityHidden(true)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: Theme.minimumTap)
                    .contentShape(Rectangle())
                }
                .listRowBackground(Theme.surface)
                .accessibilityAddTraits(selection?.id == firearm.id ? .isSelected : [])
            }
        }
        .buttonStyle(.plain)
        .listRowInsets(Theme.rowInsets)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .foregroundStyle(Theme.text)
        .tint(Theme.brass)
        .navigationTitle("Firearm")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
    }
}
