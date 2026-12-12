// Starts Range Book and opens its local SwiftData storage.

import SwiftData
import SwiftUI

// Sets up storage once and supplies it to the app's screens.
@main
struct MyApp: App {
    // Create one account state for the lifetime of the app and share it with all screens.
    @State private var auth = AuthViewModel()

    // Keep either the opened container or its error so startup can show the right screen.
    private let containerResult: Result<ModelContainer, Error> = Result {
        // Explicitly disable cloud sync; all records stay on this device.
        let configuration = ModelConfiguration(cloudKitDatabase: .none)
        // Register all four record types so their relationship is saved in the same local store.
        return try ModelContainer(
            for: Firearm.self, Part.self, Ammo.self, RangeSession.self, configurations: configuration)
    }

    // Give system tab labels the same opaque, contrast-checked palette.
    init() {
        let background = UIColor(named: "Background") ?? .systemBackground
        let secondary = UIColor(named: "SecondaryText") ?? .secondaryLabel
        let brass = UIColor(named: "Brass") ?? .tintColor
        let tabs = UITabBarAppearance()
        tabs.configureWithOpaqueBackground()
        tabs.backgroundColor = background
        for item in [tabs.stackedLayoutAppearance, tabs.inlineLayoutAppearance, tabs.compactInlineLayoutAppearance] {
            item.normal.iconColor = secondary
            item.normal.titleTextAttributes = [.foregroundColor: secondary]
            item.selected.iconColor = brass
            item.selected.titleTextAttributes = [.foregroundColor: brass]
        }
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs
    }

    // Show the app when storage opens, or a helpful message if it cannot open.
    var body: some Scene {
        // Create the app's window and share the same storage with its views.
        WindowGroup {
            switch containerResult {
            case .success(let container):
                ContentView()
                    .modelContainer(container)
                    .environment(auth)
            case .failure:
                ContentUnavailableView(
                    "Could Not Open Records",
                    systemImage: "externaldrive.badge.exclamationmark",
                    description: Text(
                        "Close and reopen Range Book to try again. Your saved records have not been removed.")
                )
                .foregroundStyle(Theme.text)
                .background(Theme.background)
            }
        }
    }
}
