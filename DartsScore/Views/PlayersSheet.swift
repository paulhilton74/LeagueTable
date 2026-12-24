import SwiftUI

struct PlayersSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var newName = ""
    @State private var renameID: UUID?
    @State private var renameText = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.players) { player in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(player.name)
                                    .font(.headline)
                                Text("\(playerStatus(player)) · \(player.legsWon) games")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Rename") {
                                renameID = player.id
                                renameText = player.name
                            }
                            .font(.caption)
                            Button("Remove") {
                                store.removePlayer(id: player.id)
                            }
                            .font(.caption)
                            .disabled(store.players.count < 2)
                            .accessibilityIdentifier("removeMatchPlayer-\(player.name)")
                        }
                        .accessibilityIdentifier("playerRow-\(player.name)")
                    }
                } header: {
                    Text("Playing this match")
                } footer: {
                    Text("Remove takes a player out of this match. They stay on the roster and keep their league scores.")
                }

                if !benchPlayers.isEmpty {
                    Section("Roster") {
                        ForEach(benchPlayers) { player in
                            HStack {
                                Text(player.name)
                                Spacer()
                                Button("Add to match") {
                                    store.addPlayer(name: player.name)
                                }
                                .accessibilityIdentifier("addRosterPlayer-\(player.name)")
                            }
                        }
                    }
                }

                Section("Add player") {
                    HStack {
                        TextField("Name", text: $newName)
                            .textInputAutocapitalization(.words)
                            .accessibilityIdentifier("newPlayerField")
                        Button("Add") {
                            store.addPlayer(name: newName)
                            newName = ""
                        }
                        .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("addPlayerButton")
                    }
                }
            }
            .navigationTitle("Players")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("playersDoneButton")
                }
            }
            .alert("Rename player", isPresented: Binding(
                get: { renameID != nil },
                set: { if !$0 { renameID = nil } }
            )) {
                TextField("Name", text: $renameText)
                Button("Save") {
                    if let renameID {
                        store.renamePlayer(id: renameID, to: renameText)
                    }
                    renameID = nil
                }
                Button("Cancel", role: .cancel) { renameID = nil }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var benchPlayers: [RosterPlayer] {
        let playing = Set(store.players.map(\.name))
        return store.roster.filter { !playing.contains($0.name) }
    }

    private func playerStatus(_ player: Player) -> String {
        switch store.settings.kind {
        case .x01:
            return "\(player.remaining) left"
        case .aroundTheClock:
            return "Aim \(player.clockLabel)"
        case .cricket, .shanghai, .countUp:
            return "Score \(player.points)"
        }
    }
}
