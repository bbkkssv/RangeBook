// Manages local accounts, salted password hashes, and the signed-in account's database.

import CryptoKit
import Foundation
import Observation
import Security
import SwiftData

// Shares login drafts and opens inventory only after choosing an authenticated account.
@MainActor
@Observable
final class AuthViewModel {
    // Keep passwords only in memory while the user completes the form.
    var username = ""
    var password = ""
    var confirmPassword = ""
    var errorMessage: String?

    // Views can read the session and choose a form without replacing the saved account list.
    private(set) var accounts: [LocalAccount] = []
    private(set) var activeAccount: LocalAccount?
    private(set) var container: ModelContainer?
    private(set) var isCreatingAccount = false
    private var accountsLoaded = false

    // Derive session labels from the account whose database is currently open.
    var isSignedIn: Bool { activeAccount != nil && container != nil }
    var savedUsername: String { activeAccount?.username ?? "" }

    // Restore the account list, upgrading the original account without moving or copying its records.
    init(isPreview: Bool = false) {
        // Previews show an empty form without reading credentials or changing saved accounts.
        if isPreview {
            isCreatingAccount = true
            return
        }
        let defaults = UserDefaults.standard
        do {
            if let data = defaults.data(forKey: "localAccounts") {
                accounts = try JSONDecoder().decode([LocalAccount].self, from: data)
            } else {
                let originalName = defaults.string(forKey: "accountUsername") ?? ""
                if !originalName.isEmpty {
                    let original = LocalAccount(id: UUID(), username: originalName, usesOriginalStore: true)
                    try saveAccounts([original])
                    defaults.set(original.id.uuidString, forKey: "activeAccountID")
                } else {
                    // Do not replace an old credential whose saved username could not be recovered.
                    guard try KeychainHelper.read("accountCredentials") == nil else {
                        errorMessage = "Could not recover the original account name. Your records have been kept."
                        return
                    }
                    try saveAccounts([])
                }
            }
            accountsLoaded = true
            isCreatingAccount = accounts.isEmpty
        } catch {
            errorMessage = "Could not read the saved accounts. Close and reopen Range Book to try again."
            return
        }

        // A saved session must still have an account, credentials, and an accessible database.
        if defaults.bool(forKey: "isSignedIn"),
            let account = accounts.first(where: { $0.id.uuidString == defaults.string(forKey: "activeAccountID") }) {
            do {
                if try KeychainHelper.read(account.credentialKey) != nil {
                    try signIn(account)
                }
            } catch {
                errorMessage = "Could not open your account. Your records are safe. Try logging in again."
            }
        }
    }

    // Switch between the two forms and discard sensitive or stale draft values.
    func showCreateAccount(_ creating: Bool) {
        isCreatingAccount = creating
        username = ""
        clearPasswords()
        if accountsLoaded { errorMessage = nil }
    }

    // Validate a unique name and password, then save a new account with an empty database.
    func createAccount() {
        defer { clearPasswords() }
        guard accountsLoaded else { return }
        errorMessage = nil
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.count >= 3 else {
            errorMessage = "Username must have at least 3 characters."
            return
        }
        guard account(named: name) == nil else {
            errorMessage = "That username is already taken. Choose another or log in."
            return
        }
        guard password.count >= 8 else {
            errorMessage = "Password must have at least 8 characters."
            return
        }
        guard password == confirmPassword else {
            errorMessage = "Passwords must match."
            return
        }

        let newAccount = LocalAccount(id: UUID(), username: name, usesOriginalStore: false)
        do {
            // Prepare storage and the updated list before saving credentials.
            let newContainer = try AccountStore.open(for: newAccount)
            let updated = accounts + [newAccount]
            let accountData = try JSONEncoder().encode(updated)
            var saltBytes = [UInt8](repeating: 0, count: 32)
            let status = SecRandomCopyBytes(kSecRandomDefault, saltBytes.count, &saltBytes)
            guard status == errSecSuccess else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
            }
            let salt = Data(saltBytes)
            let credentials = salt.base64EncodedString() + ":" + passwordHash(salt: salt)
            try KeychainHelper.save(credentials, for: newAccount.credentialKey)

            // Publish the account only after its Keychain save succeeds.
            UserDefaults.standard.set(accountData, forKey: "localAccounts")
            accounts = updated
            finishSignIn(newAccount, container: newContainer)
        } catch {
            errorMessage = "Could not create the account. Please try again."
        }
    }

    // Match a trimmed username without case sensitivity, then verify its salted password hash.
    func logIn() {
        defer { clearPasswords() }
        guard accountsLoaded else { return }
        errorMessage = nil
        do {
            guard let account = account(named: username),
                let credentials = try KeychainHelper.read(account.credentialKey)
            else {
                errorMessage = "Username or password is incorrect."
                return
            }
            let pieces = credentials.split(separator: ":")
            guard pieces.count == 2,
                let salt = Data(base64Encoded: String(pieces[0])), salt.count == 32,
                passwordHash(salt: salt) == String(pieces[1])
            else {
                errorMessage = "Username or password is incorrect."
                return
            }
            try signIn(account)
        } catch {
            errorMessage = "Could not open the account. Your records are safe. Please try again."
        }
    }

    // Close the session without deleting any account, credentials, or inventory.
    func signOut() {
        UserDefaults.standard.set(false, forKey: "isSignedIn")
        UserDefaults.standard.removeObject(forKey: "activeAccountID")
        UserDefaults.standard.removeObject(forKey: "accountUsername")
        activeAccount = nil
        container = nil
        showCreateAccount(false)
    }

    // Resolve the typed username before showing a confirmation naming the account to erase.
    func accountForReset() -> LocalAccount? {
        clearPasswords()
        guard accountsLoaded else { return nil }
        guard let account = account(named: username) else {
            errorMessage = "Enter the username of the account you want to reset."
            return nil
        }
        errorMessage = nil
        return account
    }

    // Erase only the confirmed account's records before removing its credentials and account entry.
    func resetAccount(_ account: LocalAccount) {
        defer { clearPasswords() }
        guard !isSignedIn, accountsLoaded, accounts.contains(account) else { return }
        errorMessage = nil
        let remaining = accounts.filter { $0.id != account.id }
        do {
            // Prepare the new list before making any destructive changes.
            let accountData = try JSONEncoder().encode(remaining)
            let resetContainer = try AccountStore.open(for: account)
            do {
                try SampleData.eraseAll(in: resetContainer.mainContext)
            } catch {
                resetContainer.mainContext.rollback()
                errorMessage = "Could not erase this account's records. The account was kept. Please try again."
                return
            }
            do {
                try KeychainHelper.delete(account.credentialKey)
            } catch {
                errorMessage = "This account's records were erased, but its login could not be removed. Try resetting again."
                return
            }
            UserDefaults.standard.set(accountData, forKey: "localAccounts")
            accounts = remaining
            signOut()
            showCreateAccount(true)
        } catch {
            errorMessage = "Could not open this account's records for reset. The account was kept."
        }
    }

    // Use the same username rules for login, duplicate detection, and password reset.
    private func account(named name: String) -> LocalAccount? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return accounts.first { $0.username.caseInsensitiveCompare(trimmed) == .orderedSame }
    }

    // Persist account metadata together; password salts and hashes stay in the Keychain.
    private func saveAccounts(_ updated: [LocalAccount]) throws {
        let data = try JSONEncoder().encode(updated)
        UserDefaults.standard.set(data, forKey: "localAccounts")
        accounts = updated
    }

    // A database failure leaves the login form visible and never opens another account's records.
    private func signIn(_ account: LocalAccount) throws {
        let opened = try AccountStore.open(for: account)
        finishSignIn(account, container: opened)
    }

    // Publish the session only after its own database has opened successfully.
    private func finishSignIn(_ account: LocalAccount, container: ModelContainer) {
        self.container = container
        activeAccount = account
        username = account.username
        UserDefaults.standard.set(account.id.uuidString, forKey: "activeAccountID")
        UserDefaults.standard.set(account.username, forKey: "accountUsername")
        UserDefaults.standard.set(true, forKey: "isSignedIn")
    }

    // Hash the random salt followed by the exact password, including any spaces.
    private func passwordHash(salt: Data) -> String {
        Data(SHA256.hash(data: salt + Data(password.utf8))).base64EncodedString()
    }

    // Clear both password drafts after every successful or failed attempt.
    private func clearPasswords() {
        password = ""
        confirmPassword = ""
    }
}
