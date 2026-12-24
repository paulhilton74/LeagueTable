import SwiftUI

struct SettingsSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var startingScore = 501
    @State private var doubleOut = true
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Match") {
                    Picker("Start score", selection: $startingScore) {
                        Text("301").tag(301)
                        Text("501").tag(501)
                        Text("701").tag(701)
                    }
                    .accessibilityIdentifier("startScorePicker")
                    Toggle("Double out", isOn: $doubleOut)
                        .accessibilityIdentifier("doubleOutToggle")
                }
                Section {
                    Button("Start new match", role: .destructive) {
                        confirmReset = true
                    }
                    .accessibilityIdentifier("newMatchButton")
                } footer: {
                    Text("A new match keeps the current players and resets every remaining score.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                startingScore = store.settings.startingScore
                doubleOut = store.settings.doubleOut
            }
            .alert("Start a new match?", isPresented: $confirmReset) {
                Button("Start new match", role: .destructive) {
                    store.resetMatch(startingScore: startingScore, doubleOut: doubleOut)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .presentationDetents([.medium])
    }
}
