// Saves display preferences and offers sample-data and confirmed erase actions.

import SwiftData
import SwiftUI

// Uses AppStorage so settings update the app immediately and survive relaunch.
struct SettingsView: View {
    // Read the local account and sign out without touching saved inventory.
    @Environment(AuthViewModel.self) private var auth

    // Use stacked controls at accessibility sizes so labels stay readable.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Use the app's existing context and keep confirmation and feedback local to Settings.
    @Environment(\.modelContext) private var modelContext
    @State private var isConfirmingErase = false
    @State private var dataMessage: String?
    @State private var dataError: String?

    // Share these keys with the root and badges; new installs warn at 20 rounds or fewer.
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("groupDisplay") private var groupDisplay = "MOA"
    @AppStorage("lowStockThreshold") private var lowStockThreshold = 20

    // Keep incomplete typing separate from the saved threshold and control keyboard dismissal.
    @State private var lowStockText = ""
    @FocusState private var isLowStockFocused: Bool

    // Accept the same whole-number range as the former stepper.
    private var typedLowStockThreshold: Int? {
        guard let value = Int(lowStockText), (0...100_000).contains(value) else { return nil }
        return value
    }

    // Read the installed app version rather than keeping a second hard-coded version.
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
    }

    // Organize preferences, demo actions, and About information in a standard form.
    var body: some View {
        // Let settings and explanatory text scroll on smaller screens.
        Form {
            // Show the saved username and return to login when the owner signs out.
            Section("Account") {
                Text("Signed in as \(auth.savedUsername)")
                    .fixedSize(horizontal: false, vertical: true)
                Button("Sign Out") { auth.signOut() }
                    .frame(minHeight: Theme.minimumTap)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)
            // Apply the selected theme at the root so it covers every tab and sheet.
            Section("Appearance") {
                // Let the same choices expand into a menu at the largest text sizes.
                if dynamicTypeSize.isAccessibilitySize {
                    Picker("Appearance", selection: $appearance) {
                        Text("System").tag("System")
                        Text("Light").tag("Light")
                        Text("Dark").tag("Dark")
                    }
                    .pickerStyle(.menu)
                    // Use the native large bordered style to make this menu easy to find.
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .foregroundStyle(Theme.text)
                    .frame(minHeight: Theme.minimumTap)
                    .contentShape(Rectangle())
                } else {
                    Picker("Appearance", selection: $appearance) {
                        Text("System").tag("System")
                        Text("Light").tag("Light")
                        Text("Dark").tag("Dark")
                    }
                    .pickerStyle(.segmented)
                    // Let the system size this control without stretching its text or symbols.
                    .controlSize(.large)
                    .frame(minHeight: Theme.minimumTap)
                }
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)
            // Keep both recorded units visible while choosing which appears first.
            Section("Group Size Display") {
                // Let the same choices expand into a menu at the largest text sizes.
                if dynamicTypeSize.isAccessibilitySize {
                    Picker("Group size display", selection: $groupDisplay) {
                        Text("MOA").tag("MOA")
                        Text("Inches").tag("Inches")
                    }
                    .pickerStyle(.menu)
                    // Use the native large bordered style to make this menu easy to find.
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .foregroundStyle(Theme.text)
                    .frame(minHeight: Theme.minimumTap)
                    .contentShape(Rectangle())
                } else {
                    Picker("Group size display", selection: $groupDisplay) {
                        Text("MOA").tag("MOA")
                        Text("Inches").tag("Inches")
                    }
                    .pickerStyle(.segmented)
                    // Let the system size this control without stretching its text or symbols.
                    .controlSize(.large)
                    .frame(minHeight: Theme.minimumTap)
                }
                Text("The other unit appears underneath. Group rankings still use MOA to account for distance.")
                    .font(.caption).foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)
            // A stock count at or below this threshold gets the same badge everywhere.
            Section("Low Stock Warning") {
                // Save valid numbers as they are typed without treating a blank field as zero.
                LabeledNumberField(
                    title: "Threshold (rounds)",
                    error: typedLowStockThreshold == nil
                        ? "Enter a whole number from 0 to 100,000. The saved threshold is unchanged."
                        : nil,
                    text: $lowStockText, placeholder: "Required", keyboardType: .numberPad)
                    .focused($isLowStockFocused)
                    .onChange(of: lowStockText) {
                        if let value = typedLowStockThreshold { lowStockThreshold = value }
                    }
                Text("Warn when stock is at or below this number. Valid changes save automatically.")
                    .font(.caption).foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)
            // Offer explicit demo actions without automatically replacing personal records.
            Section("Demo Data") {
                Button("Load Sample Data") { loadSampleData() }
                    .foregroundStyle(Theme.brass)
                    .frame(minHeight: Theme.minimumTap)
                Button("Erase All Data", role: .destructive) { isConfirmingErase = true }
                    .foregroundStyle(Theme.error)
                    .frame(minHeight: Theme.minimumTap)
                if let dataMessage {
                    Text(dataMessage).foregroundStyle(Theme.secondaryText)
                }
                if let dataError {
                    Text(dataError).foregroundStyle(Theme.error)
                }
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)
            // Identify the installed app and explain where its records are kept.
            Section("About") {
                LabeledContent("App", value: "Range Book")
                LabeledContent("Version", value: version)
                Text("All data stays on this phone.")
                Text("Local accounts have separate records. No online services.").foregroundStyle(Theme.secondaryText)
            }
            .listRowBackground(Theme.surface)
            .listRowInsets(Theme.rowInsets)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .foregroundStyle(Theme.text)
        .tint(Theme.brass)
        .monospacedDigit()
        .environment(\.defaultMinListRowHeight, Theme.minimumTap)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        // Restore the saved preference when opening Settings and offer a number-pad Done button.
        .onAppear { lowStockText = String(lowStockThreshold) }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                if isLowStockFocused {
                    Spacer()
                    Button("Done") { isLowStockFocused = false }
                }
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        // Require confirmation before removing all firearms and their related records.
        .sheet(isPresented: $isConfirmingErase) {
            DeleteConfirmationView(
                title: "Erase All Data?",
                message: "This deletes every firearm, part, ammo record, and range session for \(auth.savedUsername). Other accounts are not affected. This cannot be undone.",
                buttonTitle: "Erase All Data",
                isPresented: $isConfirmingErase,
                delete: { eraseAllData() },
                cancel: {}
            )
        }
    }

    // Add missing samples and report success without resetting any existing sample edits.
    private func loadSampleData() {
        dataMessage = nil
        dataError = nil
        do {
            let added = try SampleData.load(in: modelContext)
            dataMessage = added == 0 ? "Sample data already exists. Nothing was added." : "Sample data loaded."
        } catch {
            modelContext.rollback()
            dataError = "Could not load sample data: \(error.localizedDescription)"
        }
    }

    // Save the confirmed cascade deletion, or restore the records if saving fails.
    private func eraseAllData() {
        dataMessage = nil
        dataError = nil
        do {
            try SampleData.eraseAll(in: modelContext)
            dataMessage = "All records erased."
        } catch {
            modelContext.rollback()
            dataError = "Could not erase data: \(error.localizedDescription)"
        }
    }
}
