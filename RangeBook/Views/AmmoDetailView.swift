// Displays purchased ammunition, its calculated costs, and confirmed editing and deletion.

import SwiftData
import SwiftUI

// Observes the selected saved record so edits immediately appear in its detail screen.
struct AmmoDetailView: View {
    // Read the record and use the shared context and navigation dismissal action.
    let ammo: Ammo
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // Keep sheet presentation, confirmation, and storage failure separate from saved data.
    @State private var isShowingForm = false
    @State private var isConfirmingDelete = false
    @State private var deleteError: String?

    // Present session forms and confirmations once outside the list's repeated rows.
    @State private var isShowingSessionForm = false
    @State private var sessionToDelete: RangeSession?
    @State private var isConfirmingSessionDelete = false
    @State private var sessionDeleteError: String?

    // Show saved values while the record still belongs to storage.
    var body: some View {
        if ammo.modelContext != nil {
            // Keep details readable and scrollable with the purchase summary at the top.
            List {
                // Group cost and stock information in the first inset card.
                Section {
                    // Keep this detail section together in the shared Surface card.
                    VStack(alignment: .leading, spacing: Theme.medium) {
                        if let cost = ammo.costPerRound, let hundred = ammo.costPer100 {
                            LabeledContent("Cost per round") {
                                Text(cost, format: .currency(code: "USD"))
                            }
                            LabeledContent("Cost per 100") {
                                Text(hundred, format: .currency(code: "USD"))
                            }
                        } else {
                            Text("Add a price to see cost per round.")
                                .foregroundStyle(Theme.secondaryText)
                        }
                        // Summarize only recorded session results, weighting the average by reading count.
                        if let session = SessionStats.bestGroupSession(ammo.sessions),
                            let inches = session.groupSizeInches, let best = ammo.bestGroupMOA
                        {
                            LabeledContent("Best group") {
                                GroupSizeLabel(inches: inches, moa: best, alignment: .trailing)
                            }
                        }
                        if let average = ammo.averageSessionVelocity {
                            LabeledContent("Session average velocity") {
                                Text("\(average, format: .number.precision(.fractionLength(0))) fps")
                            }
                        }
                        LowStockBadge(roundsOnHand: ammo.roundsOnHand)
                        LabeledContent("Rounds on hand") {
                            Text("\(ammo.roundsOnHand, format: .number) rounds")
                        }
                    }
                    .modifier(Theme.CardStyle())
                }
                .listRowBackground(Theme.background)
                .listRowInsets(EdgeInsets())

                // Show packaging details and omit optional values that were not recorded.
                Section("Details") {
                    // Keep this detail section together in the shared Surface card.
                    VStack(alignment: .leading, spacing: Theme.medium) {
                        if !ammo.brand.isEmpty { LabeledContent("Brand", value: ammo.brand) }
                        LabeledContent("Bullet weight") {
                            Text("\(ammo.bulletWeightGrains, format: .number) grains")
                        }
                        if !ammo.bulletType.isEmpty { LabeledContent("Bullet type", value: ammo.bulletType) }
                        if let bc = ammo.ballisticCoefficient {
                            LabeledContent("Ballistic coefficient (G1)") { Text(bc, format: .number) }
                        }
                        if let velocity = ammo.advertisedVelocityFPS {
                            LabeledContent("Advertised velocity") { Text("\(velocity, format: .number) fps") }
                        }
                        if !ammo.lotNumber.isEmpty { LabeledContent("Lot number", value: ammo.lotNumber) }
                    }
                    .modifier(Theme.CardStyle())
                }
                .listRowBackground(Theme.background)
                .listRowInsets(EdgeInsets())

                if !ammo.notes.isEmpty {
                    // Let longer personal notes wrap without empty rows.
                    Section("Notes") {
                        // Keep this detail section together in the shared Surface card.
                        VStack(alignment: .leading, spacing: Theme.medium) {
                            Text(ammo.notes)
                        }
                        .modifier(Theme.CardStyle())
                    }
                    .listRowBackground(Theme.background)
                    .listRowInsets(EdgeInsets())
                }

                // List recorded sessions with the newest first and present actions at screen level.
                AmmoSessionsSection(
                    sessions: ammo.newestSessions,
                    deleteError: sessionDeleteError,
                    isShowingForm: $isShowingSessionForm,
                    sessionToDelete: $sessionToDelete,
                    isConfirmingDelete: $isConfirmingSessionDelete
                )
                // Keep the destructive action at the bottom and require confirmation.
                Section {
                    // Keep this detail section together in the shared Surface card.
                    VStack(alignment: .leading, spacing: Theme.medium) {
                        Button("Delete Ammo", role: .destructive) { isConfirmingDelete = true }
                            .foregroundStyle(Theme.error)
                    }
                    .modifier(Theme.CardStyle())
                }
                .listRowBackground(Theme.background)
                .listRowInsets(EdgeInsets())
                if let deleteError {
                    // Explain failures while keeping the restored record available.
                    Section("Could Not Delete") {
                        // Keep this detail section together in the shared Surface card.
                        VStack(alignment: .leading, spacing: Theme.medium) {
                            Text(deleteError).foregroundStyle(Theme.error)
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
            .navigationTitle(ammo.name)
            .navigationBarTitleDisplayMode(.inline)
            // Open historical session details on the existing navigation stack.
            .navigationDestination(for: RangeSession.self) { session in
                SessionDetailView(session: session)
            }
            // Start a new session draft without changing counts until Save.
            .sheet(isPresented: $isShowingSessionForm) {
                // Give the form a title and Save and Cancel navigation actions.
                NavigationStack { SessionFormView(ammo: ammo) }
            }
            // Confirm the selected session by date and distance before reversing its counts.
            .sheet(isPresented: $isConfirmingSessionDelete) { [selectedRecord = sessionToDelete] in
                // Use the shared readable confirmation with the original record actions.
                if let session = selectedRecord {
                    DeleteConfirmationView(
                        title: "Delete Session?",
                        message: "Delete \(session.displayTitle)? This reverses its round-count and inventory changes.",
                        buttonTitle: "Delete \(session.displayTitle)",
                        isPresented: $isConfirmingSessionDelete,
                        delete: {
                            deleteSession(session)
                            sessionToDelete = nil
                        },
                        cancel: { sessionToDelete = nil }
                    )
                }
            }
            // Reuse the same draft form for editing this existing record.
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { isShowingForm = true }
                        .fixedSize(horizontal: true, vertical: false)
                        .buttonStyle(.plain)
                        .frame(minWidth: Theme.minimumTap, minHeight: Theme.minimumTap)
                }
                .sharedBackgroundVisibility(.hidden)
            }
            // Present once on the screen so list rows do not create duplicate sheets.
            .sheet(isPresented: $isShowingForm) {
                // Give the form its own title and Save and Cancel actions.
                NavigationStack {
                    if let firearm = ammo.firearm {
                        AmmoFormView(firearm: firearm, ammo: ammo)
                    }
                }
            }
            // Name the record before deleting it so the user can verify the selection.
            .sheet(isPresented: $isConfirmingDelete) {
                // Use the shared readable confirmation with the original record actions.
                DeleteConfirmationView(
                    title: "Delete \(ammo.name)?",
                    message:
                        "This also deletes \(ammo.sessions.count) \(ammo.sessions.count == 1 ? "session" : "sessions") and reverses their firearm round counts. This cannot be undone.",
                    buttonTitle: "Delete Ammo",
                    isPresented: $isConfirmingDelete,
                    delete: { deleteAmmo() },
                    cancel: {}
                )
            }
        }
    }

    // Reverse session counts and save its removal as one operation.
    private func deleteSession(_ session: RangeSession) {
        sessionDeleteError = nil
        session.reverseCounts()
        modelContext.delete(session)
        do {
            try modelContext.save()
        } catch {
            // Restore the removed history and its inventory changes if saving fails.
            modelContext.rollback()
            sessionDeleteError = error.localizedDescription
        }
    }

    // Save a confirmed deletion and return to the firearm only after it succeeds.
    private func deleteAmmo() {
        deleteError = nil
        // Removing session history also removes its contribution to the surviving firearm's count.
        for session in ammo.sessions { session.reverseCounts() }
        modelContext.delete(ammo)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            // Restore the record if local storage could not save the deletion.
            modelContext.rollback()
            deleteError = error.localizedDescription
        }
    }
}

// Shows history rows while the ammo screen owns sheets and confirmations.
private struct AmmoSessionsSection: View {
    // Receive a newest-first collection and any deletion error from the parent.
    let sessions: [RangeSession]
    let deleteError: String?

    // Pass the requested form or deletion selection back to the parent screen.
    @Binding var isShowingForm: Bool
    @Binding var sessionToDelete: RangeSession?
    @Binding var isConfirmingDelete: Bool

    // Keep the add action prominent and show useful measurements in each history row.
    var body: some View {
        // Group history separately from packaging and purchase details.
        Section("Sessions") {
            if !sessions.isEmpty {
                Button {
                    isShowingForm = true
                } label: {
                    Label("Add Session", systemImage: "plus")
                        .frame(maxWidth: .infinity).padding(.vertical, Theme.small)
                }
                .buttonStyle(.bordered)
                .frame(minHeight: Theme.minimumTap)
            }
            if sessions.isEmpty {
                // Keep the same new-session action available in the empty state.
                ContentUnavailableView {
                    Label("No sessions yet", systemImage: "calendar")
                } actions: {
                    Button("Add Session") { isShowingForm = true }
                        .frame(minHeight: Theme.minimumTap)
                }
            }
            ForEach(sessions) { session in
                NavigationLink(value: session) {
                    // Keep the date, round count, and available measurements in one navigation row.
                    VStack(alignment: .leading, spacing: Theme.compact) {
                        Text(session.displayTitle)
                        Text("\(session.roundsFired) rounds").font(.subheadline)
                        if let inches = session.groupSizeInches,
                            let moa = SessionStats.groupMOA(
                                groupInches: inches,
                                distanceYards: session.distanceYards)
                        {
                            GroupSizeLabel(inches: inches, moa: moa).font(.subheadline)
                        }
                        if let average = SessionStats.average(session.velocities) {
                            Text("\(average, format: .number.precision(.fractionLength(0))) fps average")
                                .font(.subheadline).foregroundStyle(Theme.secondaryText)
                        }
                    }
                }
                // Keep the session until the user confirms its deletion.
                .swipeActions(allowsFullSwipe: false) {
                    Button("Delete", systemImage: "trash") {
                        sessionToDelete = session
                        isConfirmingDelete = true
                    }
                    .tint(Theme.destructiveFill)
                }
            }
            if let deleteError { Text(deleteError).foregroundStyle(Theme.error) }
        }
        .listRowBackground(Theme.surface)
        .listRowInsets(Theme.rowInsets)
    }
}
