// Compares saved ammunition history with summary cards and an average-group chart.

import Charts
import SwiftData
import SwiftUI

// Shows only existing records and remembers the chosen sort between launches.
struct AmmoComparisonView: View {
    // Own the comparison model for this firearm and persist only the display preference.
    @State private var viewModel: AmmoComparisonViewModel
    @AppStorage("ammoComparisonSort") private var sortChoice: AmmoComparisonSort = .bestGroup

    // Start the comparison with the firearm selected from its detail screen.
    init(firearm: Firearm) {
        _viewModel = State(initialValue: AmmoComparisonViewModel(firearm: firearm))
    }

    // Prepare one ordered snapshot for both the cards and chart on each update.
    var body: some View {
        let summaries = viewModel.summaries(sortedBy: sortChoice)
        // Keep all cards and the chart reachable without squeezing their contents.
        ScrollView {
            // Arrange the sort control, individual cards, and chart vertically.
            VStack(alignment: .leading, spacing: Theme.medium) {
                Picker("Sort By", selection: $sortChoice) {
                    ForEach(AmmoComparisonSort.allCases, id: \.self) { choice in
                        Text(choice.rawValue).tag(choice)
                    }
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

                Text(
                    "Group and velocity averages give each recorded session equal weight. Average SD includes sessions with at least three readings. Group rankings use MOA so distances remain comparable."
                )
                .font(.footnote).foregroundStyle(Theme.secondaryText)

                ForEach(summaries, id: \.ammo.persistentModelID) { summary in
                    AmmoComparisonCard(summary: summary, allSummaries: summaries)
                }
                AmmoGroupChart(summaries: summaries)

                if summaries.isEmpty {
                    Text("No ammunition records have sessions yet.")
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .padding(Theme.medium)
        }
        .background(Theme.background)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        .navigationTitle("Ammo Comparison")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// Displays one ammunition record's statistics and the numerical leaders across all cards.
private struct AmmoComparisonCard: View {
    // Receive the current card and the full comparison set for consistent badges after sorting.
    let summary: AmmoComparisonSummary
    let allSummaries: [AmmoComparisonSummary]

    // Omit missing measurements while preserving known zero stock or a recorded zero-size group.
    var body: some View {
        // Keep the name above readable statistic rows in one rounded card.
        VStack(alignment: .leading, spacing: Theme.medium) {
            Text(summary.ammo.name).font(.title3).bold()
            ComparisonStatRow(
                title: "Sessions logged", value: summary.sessionCount.formatted(),
                badge: summary.sessionCount == allSummaries.map { $0.sessionCount }.max() ? "Most" : nil)
            ComparisonStatRow(
                title: "Total rounds fired", value: summary.totalRounds.formatted(),
                badge: summary.totalRounds == allSummaries.map { $0.totalRounds }.max() ? "Most" : nil)
            if let value = summary.bestGroup, let inches = summary.bestGroupInches {
                ComparisonGroupRow(
                    title: "Best group", inches: inches, moa: value,
                    badge: AmmoComparisonViewModel.isLowest(value, among: allSummaries.map { $0.bestGroup })
                        ? "Lowest" : nil)
            }
            if let value = summary.averageGroup, let inches = summary.averageGroupInches {
                ComparisonGroupRow(
                    title: "Average group", inches: inches, moa: value,
                    badge: AmmoComparisonViewModel.isLowest(value, among: allSummaries.map { $0.averageGroup })
                        ? "Lowest" : nil)
            }
            if let value = summary.averageVelocity {
                ComparisonStatRow(
                    title: "Average velocity", value: "\(value.formatted(.number.precision(.fractionLength(0)))) fps",
                    badge: AmmoComparisonViewModel.isHighest(value, among: allSummaries.map { $0.averageVelocity })
                        ? "Highest" : nil)
            }
            if let value = summary.averageSD {
                ComparisonStatRow(
                    title: "Average SD", value: "\(value.formatted(.number.precision(.fractionLength(1)))) fps",
                    badge: AmmoComparisonViewModel.isLowest(value, among: allSummaries.map { $0.averageSD })
                        ? "Lowest" : nil)
            }
            if let value = summary.costPerRound {
                ComparisonStatRow(
                    title: "Cost per round", value: value.formatted(.currency(code: "USD")),
                    badge: AmmoComparisonViewModel.isLowest(value, among: allSummaries.map { $0.costPerRound })
                        ? "Lowest" : nil)
            }
            ComparisonStatRow(
                title: "Rounds on hand", value: summary.roundsOnHand.formatted(),
                badge: summary.roundsOnHand == allSummaries.map { $0.roundsOnHand }.max() ? "Most" : nil)
            if let date = summary.lastSession {
                ComparisonStatRow(
                    title: "Last session", value: date.formatted(.dateTime.month(.abbreviated).day().year()),
                    badge: date == allSummaries.compactMap { $0.lastSession }.max() ? "Latest" : nil)
            }
        }
        .modifier(Theme.CardStyle())
    }
}

// Keeps each value aligned with its label and adds a small badge only for a numerical leader.
private struct ComparisonStatRow: View {
    // Stack labels and values vertically when accessibility text needs more width.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Receive already formatted display text and an optional descriptive badge.
    let title: String
    let value: String
    let badge: String?

    // Let labels and values wrap as needed instead of truncating long dates or large numbers.
    var body: some View {
        // Place the label beside the result, keeping its badge underneath the value.
        (dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.small))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.medium))) {
                Text(title).font(.subheadline)
                Spacer(minLength: Theme.medium)
                // Align the result and badge on the trailing edge for easy scanning.
                VStack(alignment: .trailing, spacing: Theme.compact) {
                    Text(value).monospacedDigit().multilineTextAlignment(.trailing)
                    if let badge {
                        Text(badge)
                            .font(.caption2).bold()
                            .padding(.horizontal, Theme.small).padding(.vertical, Theme.compact)
                            .foregroundStyle(Theme.olive)
                            .background(Theme.oliveTint, in: Capsule())
                    }
                }
            }
            .accessibilityElement(children: .combine)
    }
}

// Charts only recorded average groups and keeps identically named records as separate bars.
private struct AmmoGroupChart: View {
    // Keep large chart labels outside the plot instead of squeezing them beside the bars.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Use the same ordering as the cards so the selected sort is reflected in the chart.
    let summaries: [AmmoComparisonSummary]
    // Keep the chart unit in sync with the paired values on the cards.
    @AppStorage("groupDisplay") private var groupDisplay = "MOA"

    // Label the numeric axis with the currently selected display unit.
    private var axisTitle: String { groupDisplay == "Inches" ? "Average group (in)" : "Average group (MOA)" }

    // Keep missing group measurements out of the chart rather than adding zero-height placeholders.
    private var measuredSummaries: [AmmoComparisonSummary] {
        summaries.filter { $0.averageGroup != nil }
    }

    // Show a horizontal bar for each record with a measured group average.
    var body: some View {
        let measured = measuredSummaries
        // Give the chart its own card below the ammunition cards.
        VStack(alignment: .leading, spacing: Theme.medium) {
            Text("Average Group by Ammo").font(.headline)
            if measured.isEmpty {
                Text("No recorded groups to chart.").foregroundStyle(Theme.secondaryText)
            } else {
                // Use saved record identities for categories so equal names cannot merge into one bar.
                Chart(measured, id: \.ammo.persistentModelID) { summary in
                    if let value = groupDisplay == "Inches" ? summary.averageGroupInches : summary.averageGroup {
                        BarMark(
                            x: .value(axisTitle, value),
                            y: .value("Ammo", summary.chartID)
                        )
                        .foregroundStyle(Theme.brass)
                        .annotation(position: .trailing) {
                            if !dynamicTypeSize.isAccessibilitySize {
                                Text(value, format: .number.precision(.fractionLength(2)))
                                    .font(.caption).monospacedDigit()
                            }
                        }
                        .accessibilityLabel(summary.ammo.name)
                        .accessibilityValue(
                            "\(value.formatted(.number.precision(.fractionLength(2)))) \(groupDisplay == "Inches" ? "in" : "MOA")"
                        )
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: dynamicTypeSize.isAccessibilitySize ? 2 : 4)) {
                        AxisGridLine()
                        AxisValueLabel().foregroundStyle(Theme.secondaryText)
                    }
                }
                .chartYScale(domain: measured.map { $0.chartID })
                // Replace internal category IDs with the user-entered ammunition names.
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisValueLabel {
                            if !dynamicTypeSize.isAccessibilitySize, let id = value.as(String.self),
                                let summary = measured.first(where: { $0.chartID == id })
                            {
                                Text(summary.ammo.name).foregroundStyle(Theme.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                .chartXAxisLabel {
                    Text(axisTitle).foregroundStyle(Theme.secondaryText)
                }
                .frame(height: max(180, CGFloat(measured.count) * 65))
                if dynamicTypeSize.isAccessibilitySize {
                    // Keep chart names and both units readable in the chart's existing order.
                    ForEach(measured, id: \.ammo.persistentModelID) { summary in
                        VStack(alignment: .leading, spacing: Theme.compact) {
                            Text(summary.ammo.name).bold()
                            if let inches = summary.averageGroupInches, let moa = summary.averageGroup {
                                GroupSizeLabel(inches: inches, moa: moa)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .modifier(Theme.CardStyle())
    }
}

// Keeps both group units beside the existing MOA-based comparison badge.
private struct ComparisonGroupRow: View {
    // Stack labels and values vertically when accessibility text needs more width.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Receive paired historical values and the badge already chosen by the view model.
    let title: String
    let inches: Double
    let moa: Double
    let badge: String?

    // Place preferred units first without changing which recorded group earned the badge.
    var body: some View {
        // Align the label with the paired values and their optional badge.
        (dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.small))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.medium))) {
                Text(title).font(.subheadline)
                Spacer(minLength: Theme.medium)
                // Keep the secondary unit and badge below the primary measurement.
                VStack(alignment: .trailing, spacing: Theme.compact) {
                    GroupSizeLabel(inches: inches, moa: moa, alignment: .trailing)
                    if let badge {
                        Text(badge).font(.caption2).bold()
                            .padding(.horizontal, Theme.small).padding(.vertical, Theme.compact)
                            .foregroundStyle(Theme.olive)
                            .background(Theme.oliveTint, in: Capsule())
                    }
                }
            }
    }
}
