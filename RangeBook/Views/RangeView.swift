// Makes logging a session the first action and browses inventory history by calendar or list.

import SwiftData
import SwiftUI

// Owns Range navigation and offers a shortcut back to the inventory root.
struct RangeView: View {
    // Observe saved history and ammo so additions, edits, and deletions update this tab.
    @Query(sort: \RangeSession.date, order: .reverse) private var sessions: [RangeSession]
    @Query private var ammo: [Ammo]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    // Ask the root view to open Firearms and discard any stale detail navigation.
    let openFirearms: () -> Void

    // Keep presentation and errors separate from the records being displayed.
    @State private var isShowingForm = false
    @State private var sessionToDelete: RangeSession?
    @State private var isConfirmingDelete = false
    @State private var deleteError: String?
    @State private var today = Date()

    // Remember the browsing style without changing any saved session records.
    @AppStorage("rangeHistoryStyle") private var historyStyle = "Calendar"
    @State private var selectedDay = Calendar.current.startOfDay(for: Date())

    // A new session needs ammunition that belongs to an existing firearm.
    private var canLog: Bool {
        ammo.contains { $0.firearm != nil }
    }

    // Include the preceding 30 calendar days rather than only the current month.
    private var recentSessions: [RangeSession] {
        guard let start = Calendar.current.date(byAdding: .day, value: -30, to: today) else { return [] }
        return sessions.filter { $0.date >= start && $0.date <= today }
    }

    // Fall back to the latest recorded visit when the rolling period has no activity.
    private var summary: String {
        let recent = recentSessions
        if !recent.isEmpty {
            let rounds = recent.reduce(0) { $0 + $1.roundsFired }
            // Match singular wording to a single recorded session or round.
            let sessionUnit = recent.count == 1 ? "session" : "sessions"
            let roundUnit = rounds == 1 ? "round" : "rounds"
            return "Last 30 days: \(recent.count) \(sessionUnit) · \(rounds) \(roundUnit)"
        }
        if let latest = sessions.first {
            return "Last session: \(latest.date.formatted(.dateTime.month(.abbreviated).day()))"
        }
        return "No sessions yet"
    }

    // Keep logging, recent totals, and day-grouped history together.
    var body: some View {
        // Group by local calendar day while retaining the query's newest-first row order.
        let days = Dictionary(grouping: sessions) { Calendar.current.startOfDay(for: $0.date) }
        let visibleDays = historyStyle == "Calendar"
            ? [Calendar.current.startOfDay(for: selectedDay)]
            : days.keys.sorted(by: >)
        // Range has its own history so switching tabs does not disturb other navigation.
        NavigationStack {
            // Allow all session rows and empty-state actions to scroll at larger text sizes.
            List {
                // Make the primary action full width while preserving readable Brass contrast.
                Section {
                    Button {
                        isShowingForm = true
                    } label: {
                        // Keep the clipboard and label centered in the full-width action.
                        HStack(spacing: Theme.small) {
                            Image(systemName: "pencil.and.list.clipboard")
                            Text("Log Session")
                        }
                        .font(.headline)
                        .foregroundStyle(Theme.background)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Theme.brass, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                    }
                    .buttonStyle(.plain)
                    .disabled(!canLog)
                    Text(summary)
                        .font(.caption).foregroundStyle(Theme.secondaryText)
                        // Keep one line normally, but preserve the whole summary at accessibility sizes.
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(Theme.rowInsets)

                // Keep both browsing styles available without duplicating session actions.
                Section {
                    Picker("History view", selection: $historyStyle) {
                        Text("Calendar").tag("Calendar")
                        Text("List").tag("List")
                    }
                    .pickerStyle(.segmented)
                    .controlSize(.large)
                    if historyStyle == "Calendar" {
                        RangeCalendarView(sessions: sessions, selectedDay: $selectedDay)
                    }
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)

                // Explain setup or missing history instead of leaving a blank list.
                if !canLog || sessions.isEmpty {
                    Section("Recent Sessions") {
                        if !canLog {
                            ContentUnavailableView {
                                NotebookEmptyLabel(title: "Add a firearm and its ammo first", image: "EmptyFirearms")
                            } actions: {
                                Button("Go to Firearms", action: openFirearms)
                                    .frame(minHeight: Theme.minimumTap)
                            }
                        } else if sessions.isEmpty {
                            ContentUnavailableView {
                                NotebookEmptyLabel(title: "No sessions yet", image: "EmptySessions")
                            } description: {
                                Text("Tap Log Session after your next range trip.")
                            } actions: {
                                Button("Log Session") { isShowingForm = true }
                                    .frame(minHeight: Theme.minimumTap)
                            }
                        }
                    }
                    .listRowBackground(Theme.surface)
                    .listRowInsets(Theme.rowInsets)
                }
                // Put the date in one section header instead of repeating it in every row.
                ForEach(visibleDays, id: \.self) { day in
                    Section {
                        if historyStyle == "Calendar" && days[day] == nil && !sessions.isEmpty {
                            Text("No sessions on this day. Choose a marked day to see its sessions.")
                                .foregroundStyle(Theme.secondaryText)
                        }
                        ForEach(days[day] ?? []) { session in
                            NavigationLink(value: session) {
                                RangeSessionRow(session: session)
                            }
                            // Preserve the existing confirmed deletion and count reversal.
                            .swipeActions(allowsFullSwipe: false) {
                                Button("Delete", systemImage: "trash") {
                                    sessionToDelete = session
                                    isConfirmingDelete = true
                                }
                                .tint(Theme.destructiveFill)
                            }
                        }
                    } header: {
                        NotebookHeader(title: day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                    }
                    .listRowBackground(Theme.surface)
                    .listRowInsets(
                        EdgeInsets(
                            top: Theme.compact, leading: Theme.medium,
                            bottom: Theme.compact, trailing: Theme.medium))
                }
                if let deleteError {
                    Text(deleteError).foregroundStyle(Theme.error)
                        .listRowBackground(Theme.surface)
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(Theme.small)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .foregroundStyle(Theme.text)
            .tint(Theme.brass)
            .monospacedDigit()
            .navigationTitle("Range")
            .navigationBarTitleDisplayMode(.large)
            // Supply the large-title content explicitly so its themed text remains visible.
            .toolbar {
                ToolbarItem(placement: .largeTitle) {
                    Text("Range").font(.largeTitle.bold()).foregroundStyle(Theme.text)
                        .accessibilityAddTraits(.isHeader)
                }
            }
            .toolbarBackground(Theme.background, for: .navigationBar)

            // Refresh the rolling period when returning to the tab or foreground.
            .onAppear { today = Date() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { today = Date() }
            }
            // Open the existing detail screen, including its edit and delete actions.
            .navigationDestination(for: RangeSession.self) { session in
                SessionDetailView(session: session)
            }
            // Use the same form as ammo detail, with ownership choices enabled.
            .sheet(isPresented: $isShowingForm) {
                NavigationStack { SessionFormView() }
            }
            // Capture the selected record so the first confirmation names the correct session.
            .sheet(isPresented: $isConfirmingDelete) { [selectedRecord = sessionToDelete] in
                if let session = selectedRecord {
                    DeleteConfirmationView(
                        title: "Delete Session?",
                        message: "Delete \(session.displayTitle)? This reverses its round-count and inventory changes.",
                        buttonTitle: "Delete \(session.displayTitle)",
                        isPresented: $isConfirmingDelete,
                        delete: {
                            deleteSession(session)
                            sessionToDelete = nil
                        },
                        cancel: { sessionToDelete = nil }
                    )
                }
            }
        }
    }

    // Reuse the model's count reversal and roll back both records and counts if saving fails.
    private func deleteSession(_ session: RangeSession) {
        deleteError = nil
        session.reverseCounts()
        modelContext.delete(session)
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            deleteError = error.localizedDescription
        }
    }
}

// Keeps each row compact while emphasizing its recorded group result.
private struct RangeSessionRow: View {
    // Observe the saved session and the same group preference used by Settings.
    let session: RangeSession
    @AppStorage("groupDisplay") private var groupDisplay = "MOA"
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Reuse the recorded-average formula and omit velocity when no readings exist.
    private var measurements: String {
        let basic = "\(session.distanceYards.formatted()) yd · \(session.roundsFired) rds"
        guard let average = SessionStats.average(session.velocities) else { return basic }
        return "\(basic) · \(average.formatted(.number.precision(.fractionLength(0)))) fps"
    }

    // Show only the preferred unit here; detail keeps its existing paired measurements.
    private var groupValue: Double? {
        if groupDisplay == "Inches" { return session.groupSizeInches }
        return SessionStats.groupMOA(groupInches: session.groupSizeInches, distanceYards: session.distanceYards)
    }

    // Let names and measurements grow vertically at large text sizes without fixed row heights.
    var body: some View {
        // Stack at accessibility sizes so a large result never squeezes names into fragments.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.small))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Theme.small))
        // Keep the same content and disclosure chevron in either native stack layout.
        layout {
            // Give the firearm the strongest text weight; only the ammo name truncates.
            VStack(alignment: .leading, spacing: Theme.compact) {
                // Add a small target marker without giving the row another line.
                HStack(alignment: .top, spacing: Theme.small) {
                    Image(systemName: "target").font(.caption)
                        .foregroundStyle(Theme.olive).padding(Theme.compact)
                        .background(Theme.oliveTint, in: RoundedRectangle(cornerRadius: Theme.small))
                        .accessibilityHidden(true)
                    Text(session.ammo?.firearm?.name ?? "Unavailable firearm")
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(session.ammo?.name ?? "Unavailable ammo")
                    .font(.subheadline).foregroundStyle(Theme.secondaryText)
                    .lineLimit(1).truncationMode(.tail)
                Text(measurements)
                    .font(.caption).foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let value = groupValue {
                // Keep the value and unit together so the result can be scanned quickly.
                VStack(spacing: Theme.compact) {
                    Text(value, format: .number.precision(.fractionLength(2)))
                        .font(Theme.statNumber)
                    Text(groupDisplay == "Inches" ? "in" : "MOA")
                        .font(.caption)
                }
                .foregroundStyle(Theme.olive)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
