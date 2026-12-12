// Shows account creation or login before allowing access to the local inventory.

import SwiftData
import SwiftUI

// Uses one form for both account states and confirms the destructive reset.
struct LoginView: View {
    // Share account state and the existing data context with the rest of the app.
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.modelContext) private var modelContext

    // Track only keyboard focus and whether the reset confirmation is open.
    @State private var isConfirmingReset = false
    @FocusState private var focusedField: Field?

    // Identify each text field so submitting or opening the dialog can dismiss the keyboard.
    private enum Field: Hashable {
        case username, password, confirmation
    }

    // Keep labels visible and allow the form to scroll with large text or the keyboard.
    var body: some View {
        @Bindable var auth = auth

        NavigationStack {
            Form {
                // Explain whether this phone needs a new account or an existing login.
                Section {
                    Text("Range Book").font(.largeTitle.bold())
                    Text(auth.hasAccount
                        ? "Log in to open your range book."
                        : "Create an account for this phone.")
                        .foregroundStyle(Theme.secondaryText)
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)

                // Keep the username and secure password fields together with any error below.
                Section {
                    VStack(alignment: .leading, spacing: Theme.compact) {
                        Text("Username")
                        TextField("Username", text: $auth.username)
                            .textContentType(.username)
                            .focused($focusedField, equals: .username)
                            .frame(minHeight: Theme.minimumTap)
                    }
                    VStack(alignment: .leading, spacing: Theme.compact) {
                        Text("Password")
                        SecureField("Password", text: $auth.password)
                            .textContentType(auth.hasAccount ? .password : .newPassword)
                            .focused($focusedField, equals: .password)
                            .frame(minHeight: Theme.minimumTap)
                    }
                    if !auth.hasAccount {
                        VStack(alignment: .leading, spacing: Theme.compact) {
                            Text("Confirm Password")
                            SecureField("Confirm Password", text: $auth.confirmPassword)
                                .textContentType(.newPassword)
                                .focused($focusedField, equals: .confirmation)
                                .frame(minHeight: Theme.minimumTap)
                        }
                    }
                    if let error = auth.errorMessage {
                        Text(error)
                            .font(.callout)
                            .foregroundStyle(Theme.error)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)

                // The button and keyboard Return key use the same validation and submit action.
                Section {
                    Button(action: submit) {
                        Text(auth.hasAccount ? "Log In" : "Create Account")
                            .font(.headline)
                            .foregroundStyle(Theme.background)
                            .frame(maxWidth: .infinity, minHeight: Theme.minimumTap)
                            .padding(.vertical, Theme.small)
                            .background(Theme.brass, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                    }
                    .buttonStyle(.plain)
                    if auth.hasAccount {
                        Button("Forgot password?") {
                            focusedField = nil
                            isConfirmingReset = true
                        }
                        .font(.footnote)
                        .frame(minHeight: Theme.minimumTap)
                    }
                }
                .listRowBackground(Theme.surface)
                .listRowInsets(Theme.rowInsets)
            }
            // Match the existing app appearance while keeping input unchanged by autocorrection.
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .foregroundStyle(Theme.text)
            .tint(Theme.brass)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.go)
            .onSubmit { submit() }
            .navigationTitle(auth.hasAccount ? "Log In" : "Create Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            // Reset is available only after an explicit warning about losing every saved record.
            .confirmationDialog("Reset Account?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                Button("Erase Account and All Data", role: .destructive) { eraseAndReset() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The only way to reset your password is to erase this account and all Range Book data, including every firearm, part, ammo record, and range session. This cannot be undone.")
            }
        }
    }

    // End editing and submit the appropriate form; the view model clears password drafts.
    private func submit() {
        focusedField = nil
        if auth.hasAccount {
            auth.logIn()
        } else {
            auth.createAccount()
        }
    }

    // Erase records first so a storage failure cannot expose old data to a replacement account.
    private func eraseAndReset() {
        auth.password = ""
        auth.confirmPassword = ""
        do {
            try SampleData.eraseAll(in: modelContext)
        } catch {
            modelContext.rollback()
            auth.errorMessage = "Could not erase the records. The account was kept. Please try again."
            return
        }
        auth.resetAccount()
    }
}
