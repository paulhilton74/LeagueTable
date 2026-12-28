import SwiftUI

struct SettingsSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section(store.isPractice ? "Current practice" : "Current match") {
                    if store.isPractice {
                        Text("Practice on your own")
                    }
                    Text(store.settings.kind.title)
                    if store.settings.kind.usesCountdown {
                        Text("Start score \(store.settings.startingScore)")
                        Text(store.settings.doubleOut ? "Double to win" : "Straight out")
                    }
                    if !store.isPractice {
                        Text(store.settings.bestOf == 1 ? "1 game" : "Best of \(store.settings.bestOf)")
                    }
                }
                Section("How to play") {
                    ForEach(Array(store.settings.kind.instructions.enumerated()), id: \.offset) { index, step in
                        Text("\(index + 1). \(step)")
                    }
                }
                Section {
                    Button("Start new match", role: .destructive) {
                        confirmReset = true
                    }
                    .accessibilityIdentifier("settingsNewMatchButton")
                } footer: {
                    Text("A new match returns to the home menu, where players, games, double-to-win, and best-of are chosen.")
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
        .presentationDetents([.medium, .large])
    }
}
