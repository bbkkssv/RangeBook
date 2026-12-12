// Shows local login or the Range, Firearms, Summary, and Settings tabs.

import SwiftData
import SwiftUI

// Gates the normal navigation on the shared local account state.
struct ContentView: View {
    // Read the account state created once by MyApp.
    @Environment(AuthViewModel.self) private var auth

    // Persist the root appearance so login, tabs, and sheets follow the same choice.
    @AppStorage("appearance") private var appearance = "System"

    // Start on Range each launch while allowing its empty state to open Firearms.
    @State private var selectedTab = "Range"

    // Let the setup shortcut return to the inventory root after its old records were erased.
    @State private var firearmsPath = NavigationPath()

    // Keep login and the four normal destinations inside the same themed root.
    var body: some View {
        Group {
            if auth.isSignedIn, let container = auth.container {
                // Keep each main area available through the existing tab bar.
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
                // Recreate queries and navigation destinations with this account's database.
                .modelContainer(container)
                .id(auth.activeAccount?.id)
            } else {
                LoginView()
            }
        }
        // Apply shared text, accent, and appearance styling to both sides of the login gate.
        .tint(Theme.brass)
        .foregroundStyle(Theme.text)
        .monospacedDigit()
        .background(Theme.background)
        .environment(\.defaultMinListRowHeight, Theme.minimumTap)
        .preferredColorScheme(appearance == "Light" ? .light : appearance == "Dark" ? .dark : nil)
        // Clear old navigation when signing out so reset cannot reopen a deleted record.
        .onChange(of: auth.isSignedIn) {
            if !auth.isSignedIn {
                selectedTab = "Range"
                firearmsPath = NavigationPath()
            }
        }
    }
}

// Preview the login gate without reading or changing any saved accounts.
#Preview {
    ContentView()
        .environment(AuthViewModel(isPreview: true))
}
