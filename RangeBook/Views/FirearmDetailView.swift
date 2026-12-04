// Displays a firearm's saved details, parts, ammo, costs, and editing and deletion actions.

import SwiftData
import SwiftUI

// Reads the selected SwiftData record so saved edits appear immediately on screen.
struct FirearmDetailView: View {
    // Keep the selected record and use the shared context to save a confirmed deletion.
    let firearm: Firearm
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // Track the edit sheet, deletion confirmation, and any storage failure.
    @State private var isShowingEditForm = false
    @State private var isConfirmingDelete = false
    @State private var deleteError: String?

    // Present part sheets and confirmations once at screen level, outside the list's rows.
    @State private var isShowingPartForm = false
    @State private var partToEdit: Part?
    @State private var partToDelete: Part?
    @State private var isConfirmingPartDelete = false
    @State private var partDeleteError: String?

    // Present ammo actions once on the screen rather than on repeated list rows.
    @State private var isShowingAmmoForm = false
    @State private var ammoToDelete: Ammo?
    @State private var isConfirmingAmmoDelete = false
    @State private var ammoDeleteError: String?

    // Show comparison only when at least two ammo records have recorded history.
    private var canCompareAmmo: Bool {
        firearm.ammo.filter { !$0.sessions.isEmpty }.count >= 2
    }

    // Keep comparison navigation on the existing firearm stack.
    @State private var isShowingComparison = false

    // Hide the optional section when no barrel or optic details have been recorded.
    private var hasBarrelAndOptic: Bool {
        firearm.barrelLengthInches != nil || !firearm.twistRate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || firearm.sightHeightInches != nil || firearm.zeroRangeYards != nil
    }

    // Show the record's sections and actions while it still belongs to local storage.
    var body: some View {
        // Avoid reading a removed record while navigation returns to the list after deletion.
        if firearm.modelContext != nil {
            // Keep the saved details scrollable, with optional blank values omitted.
            List {
                // Show the saved photo above the details without cropping away its contents.
                if let data = firearm.photoData, let image = UIImage(data: data) {
                    Section {
                        // Keep this detail section together in the shared Surface card.
                        VStack(alignment: .leading, spacing: Theme.medium) {
                            Image(uiImage: image).resizable().scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: 320)
                                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
                                .accessibilityLabel("Photo of \(firearm.name)")
                        }
                        .modifier(Theme.CardStyle())
                    }
                    .listRowBackground(Theme.background)
                    .listRowInsets(EdgeInsets())
                }
                // Show the identifying details without empty rows for older records.
                Section("Basics") {
                    // Keep this detail section together in the shared Surface card.
                    VStack(alignment: .leading, spacing: Theme.medium) {
                        LabeledContent("Kind", value: firearm.kind)
                        if !firearm.caliber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            LabeledContent("Caliber", value: firearm.caliber)
                        }
                        if !firearm.manufacturer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            LabeledContent("Manufacturer", value: firearm.manufacturer)
                        }
                        if !firearm.modelName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            LabeledContent("Model", value: firearm.modelName)
                        }
                    }
                    .modifier(Theme.CardStyle())
                }
                .listRowBackground(Theme.background)
                .listRowInsets(EdgeInsets())

                if hasBarrelAndOptic {
                    // Display recorded measurements with units so their meaning is clear.
                    Section("Barrel and Optic") {
                        // Keep this detail section together in the shared Surface card.
                        VStack(alignment: .leading, spacing: Theme.medium) {
                            if let length = firearm.barrelLengthInches {
                                LabeledContent("Barrel length") {
                                    Text("\(length, format: .number) in")
                                }
                            }
                            if !firearm.twistRate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                LabeledContent("Twist rate") {
                                    Text("\(firearm.twistRate) in")
                                }
                            }
                            if let height = firearm.sightHeightInches {
                                LabeledContent("Sight height") {
                                    Text("\(height, format: .number) in")
                                }
                            }
                            if let range = firearm.zeroRangeYards {
                                LabeledContent("Zero range") {
                                    Text("\(range, format: .number) yd")
                                }
                            }
                        }
                        .modifier(Theme.CardStyle())
                    }
                    .listRowBackground(Theme.background)
                    .listRowInsets(EdgeInsets())
                }

                // Show zero as well as higher counts because zero is a recorded value.
                Section("Round Count") {
                    // Keep this detail section together in the shared Surface card.
                    VStack(alignment: .leading, spacing: Theme.medium) {
                        Text("\(firearm.roundCount, format: .number) rounds")
                    }
                    .modifier(Theme.CardStyle())
                }
                .listRowBackground(Theme.background)
                .listRowInsets(EdgeInsets())

                if !firearm.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    // Give longer notes their own section so the full text can wrap.
                    Section("Notes") {
                        // Keep this detail section together in the shared Surface card.
                        VStack(alignment: .leading, spacing: Theme.medium) {
                            Text(firearm.notes)
                        }
                        .modifier(Theme.CardStyle())
                    }
                    .listRowBackground(Theme.background)
                    .listRowInsets(EdgeInsets())
                }

                // Keep parts and their calculated cost above the Ammo section.
                FirearmPartsSection(
                    firearm: firearm,
                    deleteError: partDeleteError,
                    isShowingPartForm: $isShowingPartForm,
                    partToEdit: $partToEdit,
                    partToDelete: $partToDelete,
                    isConfirmingDelete: $isConfirmingPartDelete
                )

                // Show purchased ammunition and keep presentation state on this screen.
                FirearmAmmoSection(
                    firearm: firearm,
                    deleteError: ammoDeleteError,
                    isShowingForm: $isShowingAmmoForm,
                    ammoToDelete: $ammoToDelete,
                    isConfirmingDelete: $isConfirmingAmmoDelete
                )

                if canCompareAmmo {
                    // Offer a history comparison only when there is enough ammunition history.
                    Section {
                        // Keep this detail section together in the shared Surface card.
                        VStack(alignment: .leading, spacing: Theme.medium) {
                            Button("Compare Ammo", systemImage: "chart.bar") {
                                isShowingComparison = true
                            }
                        }
                        .modifier(Theme.CardStyle())
                    }
                    .listRowBackground(Theme.background)
                    .listRowInsets(EdgeInsets())
                }

                // Keep deletion at the bottom and ask for confirmation before changing storage.
                Section {
                    // Keep this detail section together in the shared Surface card.
                    VStack(alignment: .leading, spacing: Theme.medium) {
                        Button("Delete Firearm", role: .destructive) {
                            isConfirmingDelete = true
                        }
                        .foregroundStyle(Theme.error)
                    }
                    .modifier(Theme.CardStyle())
                }
                .listRowBackground(Theme.background)
                .listRowInsets(EdgeInsets())

                if let deleteError {
                    // Keep the detail screen open and explain why deletion did not succeed.
                    Section("Could Not Delete") {
                        // Keep this detail section together in the shared Surface card.
                        VStack(alignment: .leading, spacing: Theme.medium) {
                            Text(deleteError)
                                .foregroundStyle(Theme.error)
                        }
                        .modifier(Theme.CardStyle())
                    }
                    .listRowBackground(Theme.background)
                    .listRowInsets(EdgeInsets())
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
            .navigationTitle(firearm.name)
            .navigationBarTitleDisplayMode(.inline)
            // Open recorded-history comparison without creating another navigation stack.
            .navigationDestination(isPresented: $isShowingComparison) {
                AmmoComparisonView(firearm: firearm)
            }
            // Open ammo details on the same navigation stack as this firearm.
            .navigationDestination(for: Ammo.self) { ammo in
                AmmoDetailView(ammo: ammo)
            }
            // Keep the new ammo draft separate until Save succeeds.
            .sheet(isPresented: $isShowingAmmoForm) {
                // Supply navigation actions and a title to the form sheet.
                NavigationStack {
                    AmmoFormView(firearm: firearm)
                }
            }
            // Confirm the selected ammo by name before removing it.
            .sheet(isPresented: $isConfirmingAmmoDelete) { [selectedRecord = ammoToDelete] in
                // Use the shared readable confirmation with the original record actions.
                if let ammo = selectedRecord {
                    DeleteConfirmationView(
                        title: "Delete Ammo?",
                        message:
                            "Delete \(ammo.name)? This also deletes \(ammo.sessions.count) \(ammo.sessions.count == 1 ? "session" : "sessions") and reverses their firearm round counts. This cannot be undone.",
                        buttonTitle: "Delete \(ammo.name)",
                        isPresented: $isConfirmingAmmoDelete,
                        delete: {
                            deleteAmmo(ammo)
                            ammoToDelete = nil
                        },
                        cancel: { ammoToDelete = nil }
                    )
                }
            }
            // Open the same form used for adding, now with this firearm's saved values.
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") {
                        isShowingEditForm = true
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .buttonStyle(.plain)
                    .frame(minWidth: Theme.minimumTap, minHeight: Theme.minimumTap)
                }
                .sharedBackgroundVisibility(.hidden)
            }
            // Keep edits in a draft until Save so cancelling cannot alter the record.
            .sheet(isPresented: $isShowingEditForm) {
                // Give the edit form its own title and Save and Cancel navigation actions.
                NavigationStack {
                    FirearmFormView(firearm: firearm)
                }
            }
            // Present one shared part form; capturing the selection gives each opening the right draft.
            .sheet(isPresented: $isShowingPartForm) { [partToEdit] in
                // Provide a navigation bar for the part title and Save and Cancel actions.
                NavigationStack {
                    PartFormView(firearm: firearm, part: partToEdit)
                }
            }
            // Keep part confirmation on the screen so list rows cannot present duplicate dialogs.
            .sheet(isPresented: $isConfirmingPartDelete) { [selectedRecord = partToDelete] in
                // Use the shared readable confirmation with the original record actions.
                if let part = selectedRecord {
                    DeleteConfirmationView(
                        title: "Delete Part?",
                        message: "Delete \(part.name)? This cannot be undone.",
                        buttonTitle: "Delete \(part.name)",
                        isPresented: $isConfirmingPartDelete,
                        delete: {
                            deletePart(part)
                            partToDelete = nil
                        },
                        cancel: {
                            partToDelete = nil
                        }
                    )
                }
            }
            // Include the name in the confirmation so the user can verify the selected record.
            .sheet(isPresented: $isConfirmingDelete) {
                // Use the shared readable confirmation with the original record actions.
                DeleteConfirmationView(
                    title: "Delete \(firearm.name)?",
                    message:
                        "This also deletes \(firearm.parts.count) \(firearm.parts.count == 1 ? "part" : "parts"), \(firearm.ammo.count) ammo \(firearm.ammo.count == 1 ? "record" : "records"), and \(firearm.sessionCount) \(firearm.sessionCount == 1 ? "session" : "sessions"). This cannot be undone.",
                    buttonTitle: "Delete Firearm",
                    isPresented: $isConfirmingDelete,
                    delete: {
                        deleteFirearm()
                    },
                    cancel: {}
                )
            }
        }
    }

    // Persist the confirmed deletion, then return to the list only when it succeeds.
    private func deleteFirearm() {
        deleteError = nil
        modelContext.delete(firearm)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            // Restore the saved record and show the error if storage could not save.
            modelContext.rollback()
            deleteError = error.localizedDescription
        }
    }

    // Persist a confirmed ammo removal so the relationship and list count update together.
    private func deleteAmmo(_ ammo: Ammo) {
        ammoDeleteError = nil
        // Cascading session deletion must also reverse its contribution to the surviving firearm.
        for session in ammo.sessions { session.reverseCounts() }
        modelContext.delete(ammo)
        do {
            try modelContext.save()
        } catch {
            // Restore the saved record if storage cannot save its removal.
            modelContext.rollback()
            ammoDeleteError = error.localizedDescription
        }
    }

    // Persist a confirmed part removal so its relationship and calculated cost update together.
    private func deletePart(_ part: Part) {
        partDeleteError = nil
        modelContext.delete(part)
        do {
            try modelContext.save()
        } catch {
            // Restore the part and relationship if local storage cannot save the deletion.
            modelContext.rollback()
            partDeleteError = error.localizedDescription
        }
    }
}

// Displays part rows while the enclosing detail screen owns sheets and confirmations.
private struct FirearmPartsSection: View {
    // Stack labels and values vertically when accessibility text needs more width.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Read this firearm's parts and any deletion failure reported by the detail screen.
    let firearm: Firearm
    let deleteError: String?

    // Tell the parent which form or confirmation to show without presenting from list rows.
    @Binding var isShowingPartForm: Bool
    @Binding var partToEdit: Part?
    @Binding var partToDelete: Part?
    @Binding var isConfirmingDelete: Bool

    // Show the total, part rows, and add action as one section of the detail list.
    var body: some View {
        // Place the live total first so cost changes are easy to see.
        Section("Parts") {
            LabeledContent("Build cost") {
                Text(firearm.buildCost, format: .currency(code: "USD"))
                    .monospacedDigit()
            }

            if firearm.parts.isEmpty {
                // Offer the same add action inside the empty part list.
                ContentUnavailableView {
                    Label("No parts yet", systemImage: "wrench.and.screwdriver")
                } actions: {
                    Button("Add Part") {
                        partToEdit = nil
                        isShowingPartForm = true
                    }
                    .frame(minHeight: Theme.minimumTap)
                }
            }

            ForEach(firearm.parts) { part in
                Button {
                    partToEdit = part
                    isShowingPartForm = true
                } label: {
                    // Keep the category icon, identifying text, and price in one tappable row.
                    (dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.small))
                        : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.medium))) {
                            Image(systemName: part.categorySymbol)
                                .foregroundStyle(Theme.secondaryText)
                                .frame(width: 24)
                                .accessibilityLabel(part.category)
                            // Put the optional maker below the part's name for quick scanning.
                            VStack(alignment: .leading, spacing: Theme.compact) {
                                Text(part.name)
                                if !part.maker.isEmpty {
                                    Text(part.maker)
                                        .font(.caption)
                                        .foregroundStyle(Theme.secondaryText)
                                }
                            }
                            Spacer()
                            if let cost = part.cost {
                                Text(cost, format: .currency(code: "USD"))
                                    .monospacedDigit()
                            } else {
                                Text("No cost")
                                    .foregroundStyle(Theme.secondaryText)
                            }
                        }
                        // Include the space between the text and price in the row's tap target.
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // Ask before removing a part, and leave the row visible until confirmation.
                .swipeActions(allowsFullSwipe: false) {
                    Button("Delete", systemImage: "trash") {
                        partToDelete = part
                        isConfirmingDelete = true
                    }
                    .tint(Theme.destructiveFill)
                }
            }

            if !firearm.parts.isEmpty {
                Button("Add Part", systemImage: "plus") {
                    partToEdit = nil
                    isShowingPartForm = true
                }
                .frame(minHeight: Theme.minimumTap)
            }

            if let deleteError {
                Text(deleteError)
                    .foregroundStyle(Theme.error)
            }
        }
        .listRowBackground(Theme.surface)
        .listRowInsets(Theme.rowInsets)
    }
}

// Displays ammo rows while the parent screen owns sheets and deletion confirmations.
private struct FirearmAmmoSection: View {
    // Read this firearm's ammunition and any storage error from its parent screen.
    let firearm: Firearm
    let deleteError: String?

    // Pass presentation selections back to the parent without creating dialogs on rows.
    @Binding var isShowingForm: Bool
    @Binding var ammoToDelete: Ammo?
    @Binding var isConfirmingDelete: Bool

    // Show the inventory rows, empty guidance, and add action together.
    var body: some View {
        // Keep ammunition separate from firearm parts and their build cost.
        Section("Ammo") {
            if firearm.ammo.isEmpty {
                // Offer the existing ammunition form when this list has no records.
                ContentUnavailableView {
                    Label("No ammo yet", systemImage: "shippingbox")
                } actions: {
                    Button("Add Ammo") { isShowingForm = true }
                        .frame(minHeight: Theme.minimumTap)
                }
            }
            ForEach(firearm.ammo) { ammo in
                NavigationLink(value: ammo) {
                    // Keep identity, packaging details, stock, and optional price in one row.
                    VStack(alignment: .leading, spacing: Theme.compact) {
                        Text(ammo.name)
                        LowStockBadge(roundsOnHand: ammo.roundsOnHand)
                        Text(
                            "\(ammo.bulletWeightGrains, format: .number) grains\(ammo.bulletType.isEmpty ? "" : " · " + ammo.bulletType)"
                        )
                        .font(.subheadline).foregroundStyle(Theme.secondaryText)
                        Text("\(ammo.roundsOnHand, format: .number) rounds on hand")
                            .font(.subheadline).foregroundStyle(Theme.secondaryText)
                        if let cost = ammo.costPerRound {
                            Text("\(cost, format: .currency(code: "USD")) per round")
                                .font(.subheadline).monospacedDigit()
                        }
                    }
                }
                // Leave the row in place until the user confirms its named deletion.
                .swipeActions(allowsFullSwipe: false) {
                    Button("Delete", systemImage: "trash") {
                        ammoToDelete = ammo
                        isConfirmingDelete = true
                    }
                    .tint(Theme.destructiveFill)
                }
            }
            if !firearm.ammo.isEmpty {
                Button("Add Ammo", systemImage: "plus") { isShowingForm = true }
            }
            if let deleteError {
                Text(deleteError).foregroundStyle(Theme.error)
            }
        }
        .listRowBackground(Theme.surface)
        .listRowInsets(Theme.rowInsets)
    }
}
