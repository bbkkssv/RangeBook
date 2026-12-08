// Shows inventory totals and recorded-history charts for all firearms or one selected firearm.

import Charts
import SwiftData
import SwiftUI

// Reads live saved records and lets the view model prepare a consistent filtered summary.
struct SummaryView: View {
    // Query storage directly and keep the filter local to this tab.
    @Query(sort: \Firearm.name) private var firearms: [Firearm]
    // Let total cards use the full width at accessibility text sizes.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var viewModel = SummaryViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Prepare the same filtered snapshot for every card and chart.
    var body: some View {
        let summary = viewModel.summary(for: firearms)
        // Allow all three charts to scroll without compressing their labels.
        ScrollView {
            // Place the filter first, followed by totals and the three chart cards.
            VStack(alignment: .leading, spacing: Theme.medium) {
                Picker("Firearm", selection: $viewModel.selectedFirearmID) {
                    Text("All Firearms").tag(nil as UUID?)
                    ForEach(firearms) { firearm in
                        Text(firearm.name).tag(Optional(firearm.id))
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

                // Let small total cards wrap to two columns on a narrow iPhone.
                LazyVGrid(
                    columns: dynamicTypeSize.isAccessibilitySize
                        ? [GridItem(.flexible())] : [GridItem(.adaptive(minimum: 145))], spacing: Theme.medium
                ) {
                    SummaryStatCard(title: "Total rounds fired", symbol: "list.bullet.clipboard", value: "\(summary.roundsFired.formatted()) rounds")
                    SummaryStatCard(
                        title: "Total build cost", symbol: "dollarsign.circle", value: summary.buildCost.formatted(.currency(code: "USD")))
                    SummaryStatCard(title: "Ammo on hand", symbol: "shippingbox", value: "\(summary.roundsOnHand.formatted()) rounds")
                }
                SummaryGroupChart(points: summary.groups)
                SummaryBarChart(
                    title: "Average Velocity by Ammo",
                    caption: "Each recorded velocity reading has equal weight.",
                    emptyMessage: "No velocity readings to chart.",
                    axisLabel: "Average velocity (fps)", bars: summary.velocities,
                    isCurrency: false)
                SummaryBarChart(
                    title: "Build Cost by Part Category",
                    caption: "Known part costs, from highest total to lowest.",
                    emptyMessage: "No part costs to chart.",
                    axisLabel: "Total cost ($)", bars: summary.categories,
                    isCurrency: true)
            }
            .padding(Theme.medium)
            // Animate filtered chart changes unless the user has requested reduced motion.
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: viewModel.selectedFirearmID)
        }
        .background(Theme.background)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        .navigationTitle("Summary")
        .navigationBarTitleDisplayMode(.inline)
        // Return to All Firearms if the selected record is deleted from another tab.
        .onChange(of: firearms.map { $0.id }) { _, ids in
            if let selected = viewModel.selectedFirearmID, !ids.contains(selected) {
                viewModel.selectedFirearmID = nil
            }
        }
    }
}

// Presents a compact total without truncating large numbers or larger text sizes.
private struct SummaryStatCard: View {
    // Receive formatted text; inventory arithmetic stays in the view model.
    let title: String
    let symbol: String
    let value: String

    // Keep the label above its total so cards remain readable at narrow widths.
    var body: some View {
        // Align both pieces of text at the start of the card.
        VStack(alignment: .leading, spacing: Theme.small) {
            Image(systemName: symbol).font(.subheadline)
                .foregroundStyle(Theme.secondaryText).accessibilityHidden(true)
            Text(title).font(.caption).foregroundStyle(Theme.secondaryText)
            Text(value).font(Theme.statNumber)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(Theme.CardStyle())
        .accessibilityElement(children: .combine)
    }
}

// Connects recorded groups by ammunition, with visible points even for a single session.
private struct SummaryGroupChart: View {
    // Increase grid visibility when the user requests stronger contrast.
    @Environment(\.colorSchemeContrast) private var contrast
    // Keep the plot and a full-size data legend readable at accessibility sizes.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Receive only measurements belonging to the current firearm filter.
    let points: [SummaryGroupPoint]
    // Follow the same display preference as the session and comparison screens.
    @AppStorage("groupDisplay") private var groupDisplay = "MOA"

    // Keep the plotted values and axis units consistent.
    private var axisTitle: String { groupDisplay == "Inches" ? "Group size (in)" : "Group size (MOA)" }

    // Display dated measurements with a legend or explain why the chart is empty.
    var body: some View {
        // Give the title, caption, and plot one shared card.
        VStack(alignment: .leading, spacing: Theme.medium) {
            NotebookHeader(title: "Group Size over Time")
            Text("Each point is a recorded session; each line is one ammo record.")
                .font(.caption).foregroundStyle(Theme.secondaryText)
            if points.isEmpty {
                Text("No recorded groups to chart.").foregroundStyle(Theme.secondaryText)
            } else {
                // Separate series by saved identity and use readable, unique legend labels.
                Chart(points, id: \.id) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value(axisTitle, groupDisplay == "Inches" ? point.inches : point.moa),
                        series: .value("Ammo record", point.ammoID)
                    )
                    .foregroundStyle(by: .value("Ammo", point.label))
                    .symbol(by: .value("Ammo", point.label))
                    .accessibilityLabel("\(point.label), \(point.date.formatted(date: .abbreviated, time: .omitted))")
                    .accessibilityValue(
                        "\(point.inches.formatted(.number.precision(.fractionLength(2)))) in, \(point.moa.formatted(.number.precision(.fractionLength(2)))) MOA"
                    )
                }
                .chartForegroundStyleScale(range: [Theme.brass, Theme.olive, Theme.secondaryText, Theme.text])
                .chartYAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) {
                        // Dashed rules suggest notebook paper without competing with recorded values.
                        AxisGridLine(stroke: StrokeStyle(lineWidth: contrast == .increased ? 1 : 0.5, dash: [Theme.compact, Theme.compact]))
                            .foregroundStyle(Theme.secondaryText.opacity(contrast == .increased ? 0.65 : 0.25))
                        AxisValueLabel().foregroundStyle(Theme.secondaryText)
                    }
                }
                .chartYAxisLabel {
                    Text(axisTitle).foregroundStyle(Theme.secondaryText)
                }
                .chartXAxisLabel {
                    Text("Session date").foregroundStyle(Theme.secondaryText)
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: dynamicTypeSize.isAccessibilitySize ? 2 : 4)) {
                        // Dashed rules suggest notebook paper without competing with recorded values.
                        AxisGridLine(stroke: StrokeStyle(lineWidth: contrast == .increased ? 1 : 0.5, dash: [Theme.compact, Theme.compact]))
                            .foregroundStyle(Theme.secondaryText.opacity(contrast == .increased ? 0.65 : 0.25))
                        AxisTick()
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                // Keep the legend below the plot, using full data rows instead at accessibility sizes.
                .chartLegend(position: .bottom)
                .chartLegend(dynamicTypeSize.isAccessibilitySize ? .hidden : .visible)
                .frame(height: dynamicTypeSize.isAccessibilitySize ? 400 : 280)
                if dynamicTypeSize.isAccessibilitySize {
                    // Repeat the plotted history in full-width rows so no legend text is truncated.
                    ForEach(points, id: \.id) { point in
                        VStack(alignment: .leading, spacing: Theme.compact) {
                            Text(point.label).bold()
                            Text(point.date, format: .dateTime.month().day().year())
                            GroupSizeLabel(inches: point.inches, moa: point.moa)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .modifier(Theme.CardStyle())
    }
}

// Uses the same horizontal chart layout for recorded velocities and category costs.
private struct SummaryBarChart: View {
    // Increase grid visibility when the user requests stronger contrast.
    @Environment(\.colorSchemeContrast) private var contrast
    // Move long labels below the plot when large text would crowd the bars.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Receive prepared bars and display wording rather than doing any totals here.
    let title: String
    let caption: String
    let emptyMessage: String
    let axisLabel: String
    let bars: [SummaryBar]
    let isCurrency: Bool

    // Keep category names readable and show an explanation when there are no measurements.
    var body: some View {
        // Group the chart and its explanation inside one rounded card.
        VStack(alignment: .leading, spacing: Theme.medium) {
            NotebookHeader(title: title)
            Text(caption).font(.caption).foregroundStyle(Theme.secondaryText)
            if bars.isEmpty {
                Text(emptyMessage).foregroundStyle(Theme.secondaryText)
            } else {
                // Stable keys keep separate ammunition records from merging when names match.
                Chart(bars, id: \.id) { bar in
                    BarMark(x: .value(axisLabel, bar.value), y: .value("Category", bar.id))
                        .foregroundStyle(Theme.brass)
                        .annotation(position: .trailing) {
                            if !dynamicTypeSize.isAccessibilitySize {
                                Text(formattedValue(bar.value)).font(.caption).monospacedDigit()
                            }
                        }
                        .accessibilityLabel(bar.label)
                        .accessibilityValue(formattedValue(bar.value))
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: dynamicTypeSize.isAccessibilitySize ? 2 : 4)) {
                        // Dashed rules suggest notebook paper without competing with recorded values.
                        AxisGridLine(stroke: StrokeStyle(lineWidth: contrast == .increased ? 1 : 0.5, dash: [Theme.compact, Theme.compact]))
                            .foregroundStyle(Theme.secondaryText.opacity(contrast == .increased ? 0.65 : 0.25))
                        AxisValueLabel().foregroundStyle(Theme.secondaryText)
                    }
                }
                .chartYScale(domain: bars.map { $0.id })
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisValueLabel {
                            if !dynamicTypeSize.isAccessibilitySize, let id = value.as(String.self),
                                let bar = bars.first(where: { $0.id == id })
                            {
                                Text(bar.label).foregroundStyle(Theme.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                .chartXAxisLabel {
                    Text(axisLabel).foregroundStyle(Theme.secondaryText)
                }
                .frame(height: max(180, CGFloat(bars.count) * 65))
                if dynamicTypeSize.isAccessibilitySize {
                    // Keep every category and value visible below the same chart at large text sizes.
                    ForEach(bars, id: \.id) { bar in
                        VStack(alignment: .leading, spacing: Theme.compact) {
                            Text(bar.label).bold()
                            Text(formattedValue(bar.value)).monospacedDigit()
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .modifier(Theme.CardStyle())
    }

    // Show cents for prices and one decimal for velocity so fractional means remain visible.
    private func formattedValue(_ value: Double) -> String {
        isCurrency
            ? value.formatted(.currency(code: "USD"))
            : "\(value.formatted(.number.precision(.fractionLength(0...1)))) fps"
    }
}
