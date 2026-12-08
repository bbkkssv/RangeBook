// Shows recorded session results, individual readings, and edit and delete actions.

import SwiftData
import SwiftUI

// Observes a saved session so edits refresh its statistics immediately.
struct SessionDetailView: View {
    // Read the selected record and use the shared storage and navigation actions.
    let session: RangeSession
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Keep presentation, appearance animation, and storage errors local to this screen.
    @State private var isShowingForm = false
    @State private var isConfirmingDelete = false
    @State private var showStats = false
    @State private var deleteError: String?

    // Present only data that was recorded while avoiding reads after successful deletion.
    var body: some View {
        if session.modelContext != nil {
            // Make results and individual readings scrollable on smaller screens.
            List {
                // Keep large results together and animate them into view once on appearance.
                Section {
                    // Keep this detail section together in the shared Surface card.
                    VStack(alignment: .leading, spacing: Theme.medium) {
                        if let group = session.groupSizeInches,
                            let moa = SessionStats.groupMOA(groupInches: group, distanceYards: session.distanceYards)
                        {
                            // Keep the preferred unit large and the other unit directly underneath.
                            VStack(alignment: .leading, spacing: Theme.small) {
                                Text("Group size").font(.subheadline).foregroundStyle(Theme.secondaryText)
                                GroupSizeLabel(inches: group, moa: moa).font(Theme.statNumber)
                            }
                            .padding(.vertical, Theme.small)
                        }
                        if let average = SessionStats.average(session.velocities) {
                            SessionStatCard(
                                title: "Average velocity",
                                value: "\(average.formatted(.number.precision(.fractionLength(0)))) fps")
                        }
                        if let spread = SessionStats.extremeSpread(session.velocities) {
                            SessionStatCard(title: "Extreme spread", value: "\(spread.formatted()) fps")
                        }
                        if let sd = SessionStats.standardDeviation(session.velocities) {
                            SessionStatCard(
                                title: "Sample SD",
                                value: "\(sd.formatted(.number.precision(.fractionLength(1)))) fps")
                        } else if !session.velocities.isEmpty {
                            Text("SD needs 3 or more readings").foregroundStyle(Theme.secondaryText)
                        }
                    }
                    .modifier(Theme.CardStyle())
                } header: {
                    NotebookHeader(title: "Recorded Results")
                }
                .listRowBackground(Theme.background)
                .listRowInsets(EdgeInsets())
                .opacity(showStats ? 1 : 0)
                .offset(y: showStats || reduceMotion ? 0 : Theme.medium)

                if !session.velocities.isEmpty {
                    // Number readings by recorded order, including repeated values.
                    Section {
                        // Keep this detail section together in the shared Surface card.
                        VStack(alignment: .leading, spacing: Theme.medium) {
                            ForEach(session.velocities.indices, id: \.self) { index in
                                NotebookField(title: "Reading \(index + 1)", value: Text("\(session.velocities[index], format: .number) fps"))
                            }
                        }
                        .modifier(Theme.CardStyle())
                    } header: {
                        NotebookHeader(title: "Velocities")
                    }
                    .listRowBackground(Theme.background)
                    .listRowInsets(EdgeInsets())
                }

                // Show the session date, distance, rounds, and any recorded conditions.
                Section {
                    // Keep this detail section together in the shared Surface card.
                    VStack(alignment: .leading, spacing: Theme.medium) {
                        NotebookField(title: "Date", value: Text(session.date, format: .dateTime.month().day().year()))
                        NotebookField(title: "Distance", value: Text("\(session.distanceYards, format: .number) yd"))
                        NotebookField(title: "Rounds fired", value: Text("\(session.roundsFired) rounds"))
                        if !session.location.isEmpty { NotebookField(title: "Location", value: Text(session.location)) }
                        if let temperature = session.temperatureF {
                            NotebookField(title: "Temperature", value: Text("\(temperature, format: .number) °F"))
                        }
                    }
                    .modifier(Theme.CardStyle())
                } header: {
                    NotebookHeader(title: "Session")
                }
                .listRowBackground(Theme.background)
                .listRowInsets(EdgeInsets())

                if !session.notes.isEmpty {
                    // Let optional notes wrap naturally without an empty section.
                    Section {
                        // Apply the card directly; this section contains just one view.
                        Text(session.notes)
                            .modifier(Theme.CardStyle())
                    } header: {
                        NotebookHeader(title: "Notes")
                    }
                    .listRowBackground(Theme.background)
                    .listRowInsets(EdgeInsets())
                }

                // Ask before removing history and reversing its inventory changes.
                Section {
                    // Apply the card directly; this section contains just one view.
                    Button("Delete Session", role: .destructive) { isConfirmingDelete = true }
                        .foregroundStyle(Theme.error)
                        .modifier(Theme.CardStyle())
                }
                .listRowBackground(Theme.background)
                .listRowInsets(EdgeInsets())
                if let deleteError {
                    // Leave the restored record visible if storage could not save the deletion.
                    Section {
                        // Apply the card directly; this section contains just one view.
                        Text(deleteError).foregroundStyle(Theme.error)
                            .modifier(Theme.CardStyle())
                    } header: {
                        NotebookHeader(title: "Could Not Delete")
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
            .navigationTitle(session.displayTitle)
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) { showStats = true }
            }
            // Reuse the add form with a copy of this session's saved fields.
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { isShowingForm = true }
                        .fixedSize(horizontal: true, vertical: false)
                        .buttonStyle(.plain)
                        .frame(minWidth: Theme.minimumTap, minHeight: Theme.minimumTap)
                }
                .sharedBackgroundVisibility(.hidden)
            }
            // Present one edit sheet outside the list's repeated content.
            .sheet(isPresented: $isShowingForm) {
                // Give the shared form its own title and Save and Cancel actions.
                NavigationStack {
                    if let ammo = session.ammo { SessionFormView(ammo: ammo, session: session) }
                }
            }
            // Identify the dated session and explain the count reversal before deletion.
            .sheet(isPresented: $isConfirmingDelete) {
                // Use the shared readable confirmation with the original record actions.
                DeleteConfirmationView(
                    title: "Delete \(session.displayTitle)?",
                    message: "This reverses the session's round-count and inventory changes. This cannot be undone.",
                    buttonTitle: "Delete Session",
                    isPresented: $isConfirmingDelete,
                    delete: { deleteSession() },
                    cancel: {}
                )
            }
        }
    }

    // Reverse counts and remove the session in the same save, then return to the ammo screen.
    private func deleteSession() {
        deleteError = nil
        session.reverseCounts()
        modelContext.delete(session)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            // Restore both the session and its counts if saving fails.
            modelContext.rollback()
            deleteError = error.localizedDescription
        }
    }
}

// Gives each available statistic a large readable value within the standard inset list card.
private struct SessionStatCard: View {
    // Receive only the label and already formatted measured result needed by this card.
    let title: String
    let value: String

    // Keep the label above the large result so longer text can wrap.
    var body: some View {
        // Use a vertical arrangement that adapts to the user's preferred text size.
        VStack(alignment: .leading, spacing: Theme.small) {
            Text(title).font(.subheadline).foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text(value).font(Theme.statNumber)
        }
        .padding(.vertical, Theme.small)
    }
}
