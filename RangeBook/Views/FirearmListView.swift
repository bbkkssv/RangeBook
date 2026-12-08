// Shows saved firearms and provides navigation, adding, and confirmed swipe deletion.

import SwiftData
import SwiftUI

// Keeps the inventory visible and lets the user open, add, or remove a record.
struct FirearmListView: View {
    // Stack labels and values vertically when accessibility text needs more width.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Read and save records through the same context used by the rest of the app.
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Firearm.name) private var firearms: [Firearm]

    // Track the add sheet and the selected record awaiting deletion confirmation.
    @State private var isShowingForm = false
    @State private var firearmToDelete: Firearm?
    @State private var isConfirmingDelete = false

    // Keep a storage failure visible so the user knows the deletion did not succeed.
    @State private var deleteError: String?

    // Build the inventory screen with navigation, empty-state help, and record actions.
    var body: some View {
        // Show one navigation row per firearm, with storage errors below the records.
        List {
            ForEach(firearms) { firearm in
                NavigationLink(value: firearm) {
                    // Keep the photo beside the existing identifying text.
                    (dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.small))
                        : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.medium))) {
                            FirearmThumbnail(photoData: firearm.photoData, caliber: firearm.caliber)
                            // Put the identifying details together so each link is a single row.
                            VStack(alignment: .leading, spacing: Theme.compact) {
                                Text(firearm.name)
                                Text(firearm.caliber.isEmpty ? firearm.kind : "\(firearm.caliber) · \(firearm.kind)")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.secondaryText)
                                // Include the related ammo count so the inventory is visible at a glance.
                                Text("\(firearm.ammo.count) ammo \(firearm.ammo.count == 1 ? "record" : "records")")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.secondaryText)
                                // Show the calculated dollar total only when the recorded costs are above zero.
                                if firearm.buildCost > 0 {
                                    Text(firearm.buildCost, format: .currency(code: "USD"))
                                        .font(.subheadline)
                                        .monospacedDigit()
                                }
                            }
                        }
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)
                // Ask first; a red tint avoids removing the row before confirmation.
                .swipeActions(allowsFullSwipe: false) {
                    Button("Delete", systemImage: "trash") {
                        firearmToDelete = firearm
                        isConfirmingDelete = true
                    }
                    .tint(Theme.destructiveFill)
                }
            }

            if let deleteError {
                // Explain a failed deletion while leaving the restored record in the list.
                Section("Could Not Delete") {
                    Text(deleteError)
                        .foregroundStyle(Theme.error)
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)
            }
        }
        // Explain how to begin when there are no records yet.
        .overlay {
            if firearms.isEmpty && deleteError == nil {
                ContentUnavailableView {
                    NotebookEmptyLabel(title: "Your range book is empty", image: "EmptyFirearms")

                } actions: {
                    Button("Add Firearm") {
                        isShowingForm = true
                    }
                    .frame(minHeight: Theme.minimumTap)
                }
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
        .navigationTitle("Firearms")
        .navigationBarTitleDisplayMode(.inline)
        // Use the tab's existing navigation stack to open the selected record.
        .navigationDestination(for: Firearm.self) { firearm in
            FirearmDetailView(firearm: firearm)
        }
        // Keep the add action available even after the list contains records.
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add Firearm", systemImage: "plus") {
                    isShowingForm = true
                }
                .fixedSize(horizontal: true, vertical: false)
                .buttonStyle(.plain)
                .frame(minWidth: Theme.minimumTap, minHeight: Theme.minimumTap)
            }
            .sharedBackgroundVisibility(.hidden)
        }
        // Present a separate draft so Cancel leaves the inventory unchanged.
        .sheet(isPresented: $isShowingForm) {
            // Give the form a navigation bar for its title and Save and Cancel buttons.
            NavigationStack {
                FirearmFormView()
            }
        }
        // Name the selected firearm so the user can check before deleting it.
        .sheet(isPresented: $isConfirmingDelete) { [selectedRecord = firearmToDelete] in
            // Use the shared readable confirmation with the original record actions.
            if let firearm = selectedRecord {
                DeleteConfirmationView(
                    title: "Delete Firearm?",
                    message:
                        "Delete \(firearm.name)? This also deletes \(firearm.parts.count) \(firearm.parts.count == 1 ? "part" : "parts"), \(firearm.ammo.count) ammo \(firearm.ammo.count == 1 ? "record" : "records"), and \(firearm.sessionCount) \(firearm.sessionCount == 1 ? "session" : "sessions"). This cannot be undone.",
                    buttonTitle: "Delete \(firearm.name)",
                    isPresented: $isConfirmingDelete,
                    delete: {
                        delete(firearm)
                        firearmToDelete = nil
                    },
                    cancel: {
                        firearmToDelete = nil
                    }
                )
            }
        }
    }

    // Save a confirmed deletion immediately so it remains deleted after relaunch.
    private func delete(_ firearm: Firearm) {
        deleteError = nil
        modelContext.delete(firearm)
        do {
            try modelContext.save()
        } catch {
            // Restore the saved record if storage fails instead of silently losing it.
            modelContext.rollback()
            deleteError = error.localizedDescription
        }
    }
}
