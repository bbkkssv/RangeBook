// Validates one local account and keeps its salted password hash in the Keychain.

import CryptoKit
import Foundation
import Observation
import Security

// Shares the signed-in state and form drafts with the app's screens.
@MainActor
@Observable
final class AuthViewModel {
    // Keep passwords only in memory while the user completes the form.
    var username = ""
    var password = ""
    var confirmPassword = ""
    var errorMessage: String?

    // Publish account information without letting views change it directly.
    private(set) var isSignedIn = false
    private(set) var savedUsername = ""
    private(set) var hasAccount = false

    // Store the salt and hash together so a save cannot leave only half a credential.
    private static let credentialKey = "accountCredentials"

    // Restore a session only when both the saved account name and credentials exist.
    init() {
        savedUsername = UserDefaults.standard.string(forKey: "accountUsername") ?? ""
        hasAccount = !savedUsername.isEmpty
        do {
            let credentials = try KeychainHelper.read(Self.credentialKey)
            hasAccount = hasAccount || credentials != nil
            isSignedIn = !savedUsername.isEmpty && credentials != nil
                && UserDefaults.standard.bool(forKey: "isSignedIn")
        } catch {
            // A temporarily unreadable Keychain must not let someone replace the account.
            hasAccount = true
            errorMessage = "Could not read the saved account. Try logging in again."
        }
    }

    // Validate all fields, save only a random salt and hash, then open the normal tabs.
    func createAccount() {
        defer { clearPasswords() }
        errorMessage = nil
        guard !hasAccount else { return }
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.count >= 3 else {
            errorMessage = "Username must have at least 3 characters."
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

        do {
            // Generate 32 random bytes; never use a predictable value as the salt.
            var saltBytes = [UInt8](repeating: 0, count: 32)
            let status = SecRandomCopyBytes(kSecRandomDefault, saltBytes.count, &saltBytes)
            guard status == errSecSuccess else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
            }
            let salt = Data(saltBytes)
            let credentials = salt.base64EncodedString() + ":" + passwordHash(salt: salt)
            try KeychainHelper.save(credentials, for: Self.credentialKey)

            // Write preferences only after the Keychain save succeeds.
            savedUsername = name
            username = name
            UserDefaults.standard.set(name, forKey: "accountUsername")
            hasAccount = true
            setSignedIn(true)
        } catch {
            errorMessage = "Could not save the account. Please try again."
        }
    }

    // Match usernames without case sensitivity and compare the hash of the supplied password.
    func logIn() {
        defer { clearPasswords() }
        errorMessage = nil
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            guard hasAccount, !savedUsername.isEmpty,
                name.caseInsensitiveCompare(savedUsername) == .orderedSame,
                let credentials = try KeychainHelper.read(Self.credentialKey)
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
            setSignedIn(true)
        } catch {
            errorMessage = "Could not read the saved account. Please try again."
        }
    }

    // Close the session without changing credentials or any inventory records.
    func signOut() {
        setSignedIn(false)
        username = ""
        clearPasswords()
        errorMessage = nil
    }

    // Remove credentials only after LoginView has successfully erased the app's records.
    func resetAccount() {
        defer { clearPasswords() }
        errorMessage = nil
        do {
            try KeychainHelper.delete(Self.credentialKey)
            UserDefaults.standard.removeObject(forKey: "accountUsername")
            UserDefaults.standard.removeObject(forKey: "isSignedIn")
            savedUsername = ""
            username = ""
            isSignedIn = false
            hasAccount = false
        } catch {
            errorMessage = "Records were erased, but the account could not be removed. Please try resetting again."
        }
    }

    // Hash the random salt followed by the exact password, including any spaces.
    private func passwordHash(salt: Data) -> String {
        Data(SHA256.hash(data: salt + Data(password.utf8))).base64EncodedString()
    }

    // Keep the visible session state and its saved preference in agreement.
    private func setSignedIn(_ value: Bool) {
        UserDefaults.standard.set(value, forKey: "isSignedIn")
        isSignedIn = value
    }

    // Clear both password drafts after every successful or failed attempt.
    private func clearPasswords() {
        password = ""
        confirmPassword = ""
    }
}
