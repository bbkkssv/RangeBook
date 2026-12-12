// Shows recorded range visits on a month calendar without changing stored history.

import SwiftUI

// Keeps calendar navigation separate from the existing session list and actions.
struct RangeCalendarView: View {
    // Read saved history and share the selected day with the Range screen.
    let sessions: [RangeSession]
    @Binding var selectedDay: Date
    @State private var month = Date()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Use local calendar rules for month lengths, weekdays, and daylight saving changes.
    private let calendar = Calendar.current

    // Include complete weeks so dates always align with their weekday headings.
    private var dates: [Date] {
        guard let interval = calendar.dateInterval(of: .month, for: month),
              let count = calendar.range(of: .day, in: .month, for: month) else { return [] }
        let leading = (calendar.component(.weekday, from: interval.start) - calendar.firstWeekday + 7) % 7
        let cells = ((leading + count.count + 6) / 7) * 7
        return (0..<cells).compactMap { calendar.date(byAdding: .day, value: $0 - leading, to: interval.start) }
    }

    // List each firearm once in the legend, including only this month's recorded visits.
    private var firearms: [Firearm] {
        let records = sessions.filter { calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
        var seen = Set<UUID>()
        return records.compactMap { $0.ammo?.firearm }
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    // Show month controls, a seven-column calendar, and a text legend for the dot colors.
    var body: some View {
        let days = Dictionary(grouping: sessions) { calendar.startOfDay(for: $0.date) }
        VStack(alignment: .leading, spacing: Theme.small) {
            // Month arrows remain large enough to tap and announce their purpose.
            HStack(spacing: Theme.small) {
                Button { moveMonth(-1) } label: {
                    Image(systemName: "chevron.left").frame(minWidth: Theme.minimumTap, minHeight: Theme.minimumTap)
                }
                .accessibilityLabel("Previous month")
                Text(month, format: .dateTime.month(.wide).year())
                    .font(.headline).frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
                Button { moveMonth(1) } label: {
                    Image(systemName: "chevron.right").frame(minWidth: Theme.minimumTap, minHeight: Theme.minimumTap)
                }
                .accessibilityLabel("Next month")
            }
            Button("Today") {
                month = Date()
                selectedDay = calendar.startOfDay(for: Date())
            }
            .frame(minHeight: Theme.minimumTap)

            // Scroll horizontally on narrow screens or large text rather than shrinking date targets.
            ScrollView(.horizontal) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: Theme.compact) {
                    // Weekday numbers are stable identities, even when their short labels repeat.
                    ForEach(0..<7, id: \.self) { offset in
                        let weekday = (calendar.firstWeekday - 1 + offset) % 7
                        Text(calendar.veryShortStandaloneWeekdaySymbols[weekday])
                            .font(.caption).foregroundStyle(Theme.secondaryText)
                            .accessibilityLabel(calendar.standaloneWeekdaySymbols[weekday])
                    }
                    ForEach(dates, id: \.self) { date in
                        if calendar.isDate(date, equalTo: month, toGranularity: .month) {
                            RangeCalendarDay(
                                date: date, sessions: days[date] ?? [],
                                isSelected: calendar.isDate(date, inSameDayAs: selectedDay),
                                select: { selectedDay = date }
                            )
                        } else {
                            Color.clear.frame(minHeight: Theme.minimumTap).accessibilityHidden(true)
                        }
                    }
                }
                .containerRelativeFrame(.horizontal) { width, _ in
                    max(width, dynamicTypeSize.isAccessibilitySize ? 490 : 308)
                }
            }
            // Names accompany dots so color is never the only way to identify a firearm.
            ForEach(firearms) { firearm in
                HStack(spacing: Theme.small) {
                    Circle().fill(Self.color(for: firearm)).frame(width: Theme.small, height: Theme.small)
                        .accessibilityHidden(true)
                    Text(firearm.name).font(.caption).fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("Choose a day to see its sessions below.")
                .font(.caption).foregroundStyle(Theme.secondaryText)
        }
        .buttonStyle(.plain)
        // Returning from List keeps the calendar on the day already shown below it.
        .onAppear { month = selectedDay }
    }

    // Start at the first day when changing months, avoiding invalid dates such as February 31.
    private func moveMonth(_ amount: Int) {
        guard let start = calendar.dateInterval(of: .month, for: month)?.start,
              let next = calendar.date(byAdding: .month, value: amount, to: start) else { return }
        month = next
        selectedDay = next
    }

    // Derive a repeatable accent from the saved ID so renaming a firearm never changes its color.
    static func color(for firearm: Firearm) -> Color {
        let colors: [Color] = [Theme.brass, Theme.olive, .blue, .purple, .teal, .pink]
        // Mix in each character of the saved ID, keeping the number within the palette.
        // Keep the same multiplier and remainder rule so existing colors do not change.
        var colorIndex = 0
        for character in firearm.id.uuidString.utf8 {
            colorIndex = (colorIndex * 31 + Int(character)) % colors.count
        }
        return colors[colorIndex]
    }
}

// Makes a full day tappable while keeping its marks and spoken description together.
private struct RangeCalendarDay: View {
    // Receive the recorded visits and selection action without owning or editing records.
    let date: Date
    let sessions: [RangeSession]
    let isSelected: Bool
    let select: () -> Void

    // Deduplicate firearms so multiple visits with the same firearm produce one dot.
    private var firearms: [Firearm] {
        var seen = Set<UUID>()
        return sessions.compactMap { $0.ammo?.firearm }
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.id.uuidString < $1.id.uuidString }
    }

    // Keep the day number readable and allow multiple marker rows when many firearms were used.
    var body: some View {
        // Prepare this day's unique firearms once for its dots, fallback marker, and spoken label.
        let dayFirearms = firearms
        let count = sessions.count
        let names = dayFirearms.map(\.name).joined(separator: ", ")
        let spokenLabel = "\(date.formatted(date: .complete, time: .omitted)), \(count) \(count == 1 ? "session" : "sessions")\(names.isEmpty ? "" : ", " + names)"

        Button(action: select) {
            VStack(spacing: Theme.compact) {
                Text(date, format: .dateTime.day()).font(.body.monospacedDigit())
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(Theme.small), spacing: Theme.compact), count: 3), spacing: Theme.compact) {
                    ForEach(dayFirearms) { firearm in
                        Circle().fill(RangeCalendarView.color(for: firearm))
                            .frame(width: Theme.small, height: Theme.small)
                    }
                    if !sessions.isEmpty && dayFirearms.isEmpty {
                        Circle().fill(Theme.secondaryText).frame(width: Theme.small, height: Theme.small)
                    }
                }
                .frame(minHeight: Theme.small)
            }
            .padding(.vertical, Theme.compact)
            .frame(maxWidth: .infinity, minHeight: Theme.minimumTap)
            .foregroundStyle(Theme.text)
            .background(isSelected ? Theme.oliveTint : Theme.surface, in: RoundedRectangle(cornerRadius: Theme.small))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.small)
                    .strokeBorder(isSelected ? Theme.brass : Color.clear, lineWidth: 2)
            }
        }
        .accessibilityLabel(spokenLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
