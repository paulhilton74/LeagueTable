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
                Section("Players") {
                    ForEach(store.players) { player in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(player.name)
                                    .font(.headline)
                                Text("\(player.remaining) left · \(player.legsWon) games")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Rename") {
                                renameID = player.id
                                renameText = player.name
                            }
                            .buttonStyle(.borderless)
                            .font(.caption)
                            Button("Remove", role: .destructive) {
                                store.removePlayer(id: player.id)
                            }
                            .buttonStyle(.borderless)
                            .font(.caption)
                            .disabled(store.players.count <= 1)
                            .accessibilityIdentifier("removePlayer-\(player.name)")
                            .accessibilityLabel("Remove \(player.name)")
                        }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("playerRow-\(player.name)")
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
}
