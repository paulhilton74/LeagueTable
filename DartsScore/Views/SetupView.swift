import SwiftUI

struct SetupView: View {
    @EnvironmentObject private var store: GameStore
    @State private var playerNames: [String] = ["Player 1", "Player 2"]
    @State private var newName = ""
    @State private var startingScore = 501
    @State private var doubleOut = true
    @State private var bestOf = 3
    @State private var showLeague = false

    private let bestOfOptions = [1, 3, 5, 7, 9, 11]

    var body: some View {
        NavigationStack {
            Form {
                Section("Players") {
                    ForEach(playerNames.indices, id: \.self) { index in
                        HStack {
                            TextField("Player name", text: $playerNames[index])
                                .textInputAutocapitalization(.words)
                            if playerNames.count > 1 {
                                Button("Remove", role: .destructive) {
                                    playerNames.remove(at: index)
                                }
                                .buttonStyle(.borderless)
                                .accessibilityIdentifier("setupRemovePlayer-\(index)")
                            }
                        }
                    }
                    HStack {
                        TextField("Add player", text: $newName)
                            .textInputAutocapitalization(.words)
                            .accessibilityIdentifier("setupNewPlayerField")
                        Button("Add") {
                            let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            playerNames.append(trimmed)
                            newName = ""
                        }
                        .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("setupAddPlayerButton")
                    }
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
                            playerNames: playerNames,
                            startingScore: startingScore,
                            doubleOut: doubleOut,
                            bestOf: bestOf
                        )
                    }
                    .disabled(cleanedNames.isEmpty)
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
            .onAppear {
                if !store.setupPlayers.isEmpty {
                    playerNames = store.setupPlayers
                }
            }
        }
    }

    private var cleanedNames: [String] {
        playerNames
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var matchFooter: String {
        let games = bestOf == 1 ? "1 game" : "best of \(bestOf), first to \((bestOf / 2) + 1)"
        let finish = doubleOut ? "A double is needed to win." : "Any finish wins."
        return "This match is \(games). \(finish)"
    }
}
