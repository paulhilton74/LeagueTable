import SwiftUI

struct SettingsSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Current match") {
                    Text("Start score \(store.settings.startingScore)")
                    Text(store.settings.doubleOut ? "Double to win" : "Straight out")
                    Text(store.settings.bestOf == 1 ? "1 game" : "Best of \(store.settings.bestOf)")
                }
                Section {
                    Button("Start new match", role: .destructive) {
                        confirmReset = true
                    }
                    .accessibilityIdentifier("settingsNewMatchButton")
                } footer: {
                    Text("A new match returns to the setup screen, where double-to-win and best-of are chosen.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Start a new match?", isPresented: $confirmReset) {
                Button("Start new match", role: .destructive) {
                    store.showSetupForNewMatch()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .presentationDetents([.medium])
    }
}
