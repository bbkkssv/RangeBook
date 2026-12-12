// Starts Range Book with shared local account state.

import SwiftUI

// Creates shared login state and applies the app-wide tab appearance.
@main
struct MyApp: App {
    // Create one account state for the lifetime of the app and share it with all screens.
    @State private var auth = AuthViewModel()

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

    // Let account state supply the correct database after login.
    var body: some Scene {
        // Share one account state; the login screen does not need an inventory database.
        WindowGroup {
            ContentView()
                .environment(auth)
        }
    }
}
