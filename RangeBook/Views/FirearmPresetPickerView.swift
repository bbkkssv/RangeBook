// Lets the user search offline presets and apply one to an unsaved firearm form.

import SwiftUI

// Show manufacturer sections while the parent form owns the draft and selected preset action.
struct FirearmPresetPickerView: View {
    // Receive the already-loaded catalog and apply only a tapped selection.
    let presets: [FirearmPreset]
    let onSelect: (FirearmPreset) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    // Prepare matching rows once per update and keep their existing model sort order.
    var body: some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let matches = presets.filter {
            query.isEmpty || [$0.displayName, $0.manufacturer, $0.modelName, $0.caliber, $0.configuration]
                .joined(separator: " ").localizedStandardContains(query)
        }
        let groups = Dictionary(grouping: matches, by: \.manufacturer)
        let manufacturers = groups.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }

        NavigationStack {
            List {
                // Explain an empty search without hiding the search field or Cancel action.
                if matches.isEmpty {
                    ContentUnavailableView.search(text: query)
                        .listRowBackground(Theme.background)
                }
                ForEach(manufacturers, id: \.self) { manufacturer in
                    Section(manufacturer) {
                        ForEach(groups[manufacturer] ?? []) { preset in
                            Button {
                                onSelect(preset)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: Theme.compact) {
                                    Text(preset.displayName)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(preset.caliber + " · " + (preset.barrelLengthInches == nil
                                        ? "Barrel length not listed"
                                        : preset.barrelLengthText + " in barrel"))
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, minHeight: Theme.minimumTap, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .listRowBackground(Theme.surface)
                    .listRowInsets(Theme.rowInsets)
                }
            }
            // Match the form's colors and let large text wrap and scroll naturally.
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .foregroundStyle(Theme.text)
            .tint(Theme.brass)
            .environment(\.defaultMinListRowHeight, Theme.minimumTap)
            // Keep search visible at the top instead of allowing automatic bottom placement.
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search presets")
            .navigationTitle("Choose a Preset")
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
