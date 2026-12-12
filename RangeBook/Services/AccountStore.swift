// Gives each local account its own inventory database without changing the four record models.

import Foundation
import SwiftData

// Save only the account's identity and storage choice in preferences, never its password.
struct LocalAccount: Codable, Equatable, Identifiable {
    // A permanent ID keeps credentials and records separate even when usernames are reused.
    let id: UUID
    let username: String
    let usesOriginalStore: Bool

    // Keep the original account's Keychain item so upgrading does not change its password.
    var credentialKey: String {
        usesOriginalStore ? "accountCredentials" : "accountCredentials." + id.uuidString
    }
}

// Keep the database-opening code in one small place for login and account reset.
enum AccountStore {
    // Open the original database for the upgraded account, or a separate file for a new account.
    static func open(for account: LocalAccount) throws -> ModelContainer {
        let configuration: ModelConfiguration
        if account.usesOriginalStore {
            configuration = ModelConfiguration(cloudKitDatabase: .none)
        } else {
            let folder = URL.applicationSupportDirectory.appendingPathComponent("Accounts", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appendingPathComponent(account.id.uuidString + ".store")
            configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
        }
        return try ModelContainer(
            for: Firearm.self, Part.self, Ammo.self, RangeSession.self, configurations: configuration)
    }
}
