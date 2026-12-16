// Offers a quick stock increase for existing ammo or the full form for a new product.

import SwiftData
import SwiftUI

// Keep the choice and form inside one sheet so Save and Cancel both return to the firearm.
struct AddAmmoView: View {
    // Read only this firearm's inventory, which belongs to the signed-in account.
    let firearm: Firearm
    @Environment(\.dismiss) private var dismiss

    // Choose a form without changing any saved record.
    @State private var selectedAmmo: Ammo?
    @State private var isAddingNew = false

    // Show existing choices alphabetically, retaining distinct records with the same name.
    var body: some View {
        if isAddingNew {
            AmmoFormView(firearm: firearm)
        } else if let selectedAmmo {
            AmmoRestockView(ammo: selectedAmmo)
        } else {
            List {
                // New products still use the existing complete form and validation.
                Section {
                    Button("New Ammo", systemImage: "plus") { isAddingNew = true }
                        .frame(minHeight: Theme.minimumTap)
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)

                // A single tap opens a short purchase form using the saved product details.
                Section {
                    if firearm.ammo.isEmpty {
                        Text("No ammo saved for this firearm yet. Choose New Ammo to add the first record.")
                            .foregroundStyle(Theme.secondaryText)
                    }
                    ForEach(firearm.ammo.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }) { ammo in
                        Button {
                            selectedAmmo = ammo
                        } label: {
                            VStack(alignment: .leading, spacing: Theme.compact) {
                                Text(ammo.name).fixedSize(horizontal: false, vertical: true)
                                Text("\(ammo.bulletWeightGrains, format: .number) grains · \(ammo.roundsOnHand, format: .number) rounds on hand")
                                    .font(.subheadline).foregroundStyle(Theme.secondaryText)
                                if !ammo.lotNumber.isEmpty {
                                    Text("Lot \(ammo.lotNumber)")
                                        .font(.subheadline).foregroundStyle(Theme.secondaryText)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: Theme.minimumTap, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("Select Existing Ammo")
                } footer: {
                    Text("Add more rounds to a saved record. Use New Ammo for a different product or a lot you want to track separately.")
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .foregroundStyle(Theme.text)
            .tint(Theme.brass)
            .navigationTitle("Add Ammo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .frame(minHeight: Theme.minimumTap)
                }
            }
        }
    }
}

// Ask only for the new quantity and optional cost; product details stay on the saved record.
private struct AmmoRestockView: View {
    // Save through the active account's context and dismiss the whole add-ammo sheet.
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: AmmoRestockViewModel

    // Preserve draft input across redraws without editing the saved ammo until Save.
    init(ammo: Ammo) {
        _viewModel = State(initialValue: AmmoRestockViewModel(ammo: ammo))
    }

    // Keep the two fields and resulting stock visible in a scrollable form.
    var body: some View {
        Form {
            Section("Existing Ammo") {
                Text(viewModel.ammo.name).font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(viewModel.ammo.roundsOnHand, format: .number) rounds on hand")
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            Section {
                LabeledNumberField(
                    title: "Rounds to add", error: viewModel.roundsError,
                    text: $viewModel.roundsText, placeholder: "Required", keyboardType: .numberPad)
                LabeledNumberField(
                    title: "Price paid for these rounds (dollars)", error: viewModel.priceError,
                    text: $viewModel.priceText)
                if let total = viewModel.resultingStock {
                    Text("New stock: \(total, format: .number) rounds")
                }
            } header: {
                Text("Add More")
            } footer: {
                Text("Adds to rounds purchased and rounds on hand. Price is optional; cost per round uses total recorded spending divided by total purchased rounds.")
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)

            if let error = viewModel.saveError {
                Section("Could Not Save") { Text(error).foregroundStyle(Theme.error) }
                    .listRowBackground(Theme.surface)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .foregroundStyle(Theme.text)
        .tint(Theme.brass)
        .monospacedDigit()
        .navigationTitle("Add Rounds")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        // Nothing changes on Cancel; a successful save closes the sheet.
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
