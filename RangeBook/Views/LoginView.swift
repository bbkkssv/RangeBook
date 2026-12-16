// Shows account creation or login before allowing access to the local inventory.

import SwiftUI

// Uses one form for both account states and confirms the destructive reset.
struct LoginView: View {
    // Share account state without opening any inventory database on the login screen.
    @Environment(AuthViewModel.self) private var auth

    // Capture the exact account named by the reset dialog so later typing cannot change its target.
    @State private var isConfirmingReset = false
    @State private var accountToReset: LocalAccount?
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
                    Text(auth.isCreatingAccount
                        ? "Create an account with its own range book on this phone."
                        : "Log in to open your range book.")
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
                            .modifier(Theme.EntryFieldStyle())
                            .frame(minHeight: Theme.minimumTap)
                    }
                    VStack(alignment: .leading, spacing: Theme.compact) {
                        Text("Password")
                        SecureField("Password", text: $auth.password)
                            .textContentType(auth.isCreatingAccount ? .newPassword : .password)
                            .focused($focusedField, equals: .password)
                            .modifier(Theme.EntryFieldStyle())
                            .frame(minHeight: Theme.minimumTap)
                    }
                    if auth.isCreatingAccount {
                        VStack(alignment: .leading, spacing: Theme.compact) {
                            Text("Confirm Password")
                            SecureField("Confirm Password", text: $auth.confirmPassword)
                                .textContentType(.newPassword)
                                .focused($focusedField, equals: .confirmation)
                                .modifier(Theme.EntryFieldStyle())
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
                        Text(auth.isCreatingAccount ? "Create Account" : "Log In")
                            .font(.headline)
                            .foregroundStyle(Theme.background)
                            .frame(maxWidth: .infinity, minHeight: Theme.minimumTap)
                            .padding(.vertical, Theme.small)
                            .background(Theme.brass, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                    }
                    .buttonStyle(.plain)
                    // Both forms stay available, including after signing out of an existing account.
                    Button(auth.isCreatingAccount ? "Already have an account? Log In" : "Create Account") {
                        focusedField = nil
                        auth.showCreateAccount(!auth.isCreatingAccount)
                    }
                    .frame(minHeight: Theme.minimumTap)
                    if !auth.isCreatingAccount {
                        Button("Forgot password?") {
                            focusedField = nil
                            accountToReset = auth.accountForReset()
                            isConfirmingReset = accountToReset != nil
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
            .navigationTitle(auth.isCreatingAccount ? "Create Account" : "Log In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            // Name the affected account and make clear that other accounts keep their records.
            .confirmationDialog("Reset Account?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                Button("Erase This Account and Its Data", role: .destructive) {
                    if let accountToReset { auth.resetAccount(accountToReset) }
                    accountToReset = nil
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Resetting \(accountToReset?.username ?? "") erases that account and all of its firearms, parts, ammo records, and range sessions. Other accounts are not affected. This cannot be undone.")
            }
        }
    }

    // End editing and submit the appropriate form; the view model clears password drafts.
    private func submit() {
        focusedField = nil
        if auth.isCreatingAccount {
            auth.createAccount()
        } else {
            auth.logIn()
        }
    }
}
