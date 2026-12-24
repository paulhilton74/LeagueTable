import SwiftUI

struct SetupView: View {
    @EnvironmentObject private var store: GameStore
    @State private var newName = ""
    @State private var startingScore = 501
    @State private var doubleOut = true
    @State private var bestOf = 3
    @State private var showLeague = false
    @State private var renameID: UUID?
    @State private var renameText = ""

    private let bestOfOptions = [1, 3, 5, 7, 9, 11]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(store.roster) { player in
                        HStack {
                            Text(player.name)
                            Spacer()
                            Button("Rename") {
                                renameID = player.id
                                renameText = player.name
                            }
                            .buttonStyle(.borderless)
                            .font(.caption)
                            Toggle("Playing", isOn: Binding(
                                get: { store.selectedPlayerIDs.contains(player.id) },
                                set: { store.setPlayerSelected(player.id, isSelected: $0) }
                            ))
                            .labelsHidden()
                            .accessibilityIdentifier("selectPlayer-\(player.name)")
                            .accessibilityLabel("Playing \(player.name)")
                        }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("rosterRow-\(player.name)")
                    }

                    HStack {
                        TextField("Add player", text: $newName)
                            .textInputAutocapitalization(.words)
                            .accessibilityIdentifier("setupNewPlayerField")
                        Button("Add") {
                            store.addRosterPlayer(name: newName)
                            newName = ""
                        }
                        .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("setupAddPlayerButton")
                    }
                } header: {
                    Text("Players")
                } footer: {
                    Text("Added players stay on the roster. Tick who is playing this match. Their league scores stay even when they sit out.")
                }

                Section("Match") {
                    Picker("Start score", selection: $startingScore) {
                        Text("301").tag(301)
                        Text("501").tag(501)
                        Text("701").tag(701)
                    }
                    .accessibilityIdentifier("setupStartScorePicker")

                    Toggle("Double to win", isOn: $doubleOut)
                        .accessibilityIdentifier("setupDoubleOutToggle")

                    Picker("Best of", selection: $bestOf) {
                        ForEach(bestOfOptions, id: \.self) { value in
                            Text(value == 1 ? "1 game" : "Best of \(value)").tag(value)
                        }
                    }
                    .accessibilityIdentifier("setupBestOfPicker")
                }

                Section {
                    Button("Start match") {
                        store.startMatch(
                            startingScore: startingScore,
                            doubleOut: doubleOut,
                            bestOf: bestOf
                        )
                    }
                    .disabled(store.selectedPlayers.isEmpty)
                    .accessibilityIdentifier("startMatchButton")
                } footer: {
                    Text(matchFooter)
                }
            }
            .navigationTitle("New match")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("League table") { showLeague = true }
                        .accessibilityIdentifier("setupLeagueButton")
                }
            }
            .sheet(isPresented: $showLeague) {
                LeagueTableView()
                    .environmentObject(store)
            }
            .alert("Rename player", isPresented: Binding(
                get: { renameID != nil },
                set: { if !$0 { renameID = nil } }
            )) {
                TextField("Name", text: $renameText)
                Button("Save") {
                    if let renameID {
                        store.renameRosterPlayer(id: renameID, to: renameText)
                    }
                    renameID = nil
                }
                Button("Cancel", role: .cancel) { renameID = nil }
            }
        }
    }

    private var matchFooter: String {
        let games = bestOf == 1 ? "1 game" : "best of \(bestOf), first to \((bestOf / 2) + 1)"
        let finish = doubleOut ? "A double is needed to win." : "Any finish wins."
        let playing = store.selectedPlayers.map(\.name).joined(separator: ", ")
        let lineup = playing.isEmpty ? "Select at least one player." : "Playing: \(playing)."
        return "\(lineup) This match is \(games). \(finish)"
    }
}
