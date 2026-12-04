// Organizes the app into Range, Firearms, Summary, and Settings tabs.

import SwiftData
import SwiftUI

// Provides the main navigation so each tab keeps its own navigation stack.
struct ContentView: View {
    // Persist the root appearance so all tabs and presented screens follow the same choice.
    @AppStorage("appearance") private var appearance = "System"

    // Start on Range each launch while allowing its empty state to open Firearms.
    @State private var selectedTab = "Range"

    // Let the setup shortcut return to the inventory root after its old records were erased.
    @State private var firearmsPath = NavigationPath()

    // Build the four main destinations using the current SwiftUI Tab API.
    var body: some View {
        // Keep the main areas available through the tab bar.
        TabView(selection: $selectedTab) {
            Tab("Range", systemImage: "target", value: "Range") {
                RangeView {
                    firearmsPath = NavigationPath()
                    selectedTab = "Firearms"
                }
            }
            Tab("Firearms", systemImage: "list.bullet.rectangle", value: "Firearms") {
                // Give the inventory its own navigation history and toolbar.
                NavigationStack(path: $firearmsPath) {
                    FirearmListView()
                }
            }
            Tab("Summary", systemImage: "chart.bar", value: "Summary") {
                // Give the summary its own navigation title and history.
                NavigationStack {
                    SummaryView()
                }
            }
            Tab("Settings", systemImage: "gearshape", value: "Settings") {
                // Give Settings its own navigation title and history.
                NavigationStack {
                    SettingsView()
                }
            }
        }
        // Apply shared text, accent, and number styling to every tab and sheet.
        .tint(Theme.brass)
        .foregroundStyle(Theme.text)
        .monospacedDigit()
        .background(Theme.background)
        .environment(\.defaultMinListRowHeight, Theme.minimumTap)
        .preferredColorScheme(appearance == "Light" ? .light : appearance == "Dark" ? .dark : nil)
    }
}

// Use temporary storage so the preview never changes the user's saved inventory.
#Preview {
    ContentView()
        // Include parts, ammo, and sessions in temporary preview storage just as the app does in local storage.
        .modelContainer(for: [Firearm.self, Part.self, Ammo.self, RangeSession.self], inMemory: true)
}
