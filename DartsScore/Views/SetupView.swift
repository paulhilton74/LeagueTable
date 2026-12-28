import SwiftUI

struct SetupView: View {
    @EnvironmentObject private var store: GameStore
    @State private var newName = ""
    @State private var gameKind: GameKind = .x01
    @State private var startingScore = 501
    @State private var doubleOut = true
    @State private var bestOf = 3
    @State private var practicePlayerName = ""
    @State private var showLeague = false
    @State private var showHeatmap = false
    @State private var renameID: UUID?
    @State private var renameText = ""

    private let bestOfOptions = [1, 3, 5, 7, 9, 11]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    playersMenu
                    gamesMenu
                    instructionsMenu
                    matchMenu
                    practiceMenu
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, store.canContinueMatch ? 140 : 100)
            }
            .onAppear {
                if practicePlayerName.isEmpty || !store.roster.contains(where: { $0.name == practicePlayerName }) {
                    practicePlayerName = store.roster.first?.name ?? ""
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .contentMargins(.bottom, store.canContinueMatch ? 140 : 88, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    if store.canContinueMatch {
                        Button {
                            store.continueMatch()
                        } label: {
                            Text(store.isPractice ? "Continue practice" : "Continue match")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.win)
                        .foregroundStyle(.black)
                        .accessibilityIdentifier("continueMatchButton")
                    }
                    Button {
                        store.startMatch(
                            kind: gameKind,
                            startingScore: startingScore,
                            doubleOut: doubleOut,
                            bestOf: bestOf
                        )
                    } label: {
                        Text("Start match")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.gold)
                    .foregroundStyle(.black)
                    .disabled(store.selectedPlayers.isEmpty)
                    .accessibilityIdentifier("startMatchButton")
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity)
                .background(Theme.background.ignoresSafeArea(edges: .bottom))
            }
            .navigationTitle("Darts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Heatmap") { showHeatmap = true }
                        .accessibilityIdentifier("setupHeatmapButton")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("League table") { showLeague = true }
                        .accessibilityIdentifier("setupLeagueButton")
                }
            }
            .sheet(isPresented: $showHeatmap) {
                HeatmapView()
                    .environmentObject(store)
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

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Home")
                .font(.largeTitle.weight(.heavy))
                .foregroundStyle(Theme.cream)
            Text("Add names, choose who is playing, then pick a game.")
                .font(.subheadline)
                .foregroundStyle(Theme.cream.opacity(0.75))
        }
        .accessibilityIdentifier("homeTitle")
    }

    private var playersMenu: some View {
        menuCard(title: "Players") {
            VStack(spacing: 10) {
                ForEach(store.roster) { player in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(player.name)
                                .font(.headline)
                                .foregroundStyle(Theme.cream)
                            Text(store.selectedPlayerIDs.contains(player.id) ? "Playing" : "Sitting out")
                                .font(.caption)
                                .foregroundStyle(store.selectedPlayerIDs.contains(player.id) ? Theme.gold : .secondary)
                        }
                        Spacer()
                        Button("Rename") {
                            renameID = player.id
                            renameText = player.name
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.borderless)
                        Button("Remove") {
                            store.removeRosterPlayer(id: player.id)
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.borderless)
                        .foregroundStyle(Theme.bust)
                        .accessibilityIdentifier("removePlayer-\(player.name)")
                        Toggle("Playing", isOn: Binding(
                            get: { store.selectedPlayerIDs.contains(player.id) },
                            set: { store.setPlayerSelected(player.id, isSelected: $0) }
                        ))
                        .labelsHidden()
                        .accessibilityIdentifier("selectPlayer-\(player.name)")
                        .accessibilityLabel("Playing \(player.name)")
                    }
                    .padding(10)
                    .background(Theme.panelRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("rosterRow-\(player.name)")
                }

                HStack {
                    TextField("Add player", text: $newName)
                        .textInputAutocapitalization(.words)
                        .padding(10)
                        .background(Theme.panelRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .accessibilityIdentifier("setupNewPlayerField")
                    Button("Add") {
                        store.addRosterPlayer(name: newName)
                        newName = ""
                    }
                    .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("setupAddPlayerButton")
                }

                Text("Added players stay on the roster. Tick who is playing, or remove a name.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var gamesMenu: some View {
        menuCard(title: "Games") {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(GameKind.allCases) { kind in
                    Button {
                        gameKind = kind
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(kind.title)
                                .font(.headline)
                                .foregroundStyle(gameKind == kind ? Color.black : Theme.cream)
                            Text(kind.summary)
                                .font(.caption)
                                .foregroundStyle(gameKind == kind ? Color.black.opacity(0.7) : Theme.cream.opacity(0.7))
                                .lineLimit(3)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
                        .padding(12)
                        .background(gameKind == kind ? Theme.gold : Theme.panelRaised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(gameKind == kind ? Theme.win : Color.clear, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("setupGame-\(kind.title)")
                    .accessibilityAddTraits(gameKind == kind ? .isSelected : [])
                }
            }
            .accessibilityIdentifier("setupGamePicker")
        }
    }

    private var instructionsMenu: some View {
        menuCard(title: "How to play \(gameKind.title)") {
            VStack(alignment: .leading, spacing: 8) {
                Text(gameKind.summary)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.cream)
                    .accessibilityIdentifier("gameSummary")
                ForEach(Array(gameKind.instructions.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(index + 1).")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.gold)
                            .frame(width: 22, alignment: .leading)
                        Text(step)
                            .font(.subheadline)
                            .foregroundStyle(Theme.cream)
                    }
                }
            }
            .accessibilityIdentifier("gameInstructions")
        }
    }

    private var practiceMenu: some View {
        menuCard(title: "Practice") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Throw on your own. Practice uses the game selected above and does not change the league table. Your darts still count on the heatmap.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Picker("Practising", selection: $practicePlayerName) {
                    ForEach(store.roster) { player in
                        Text(player.name).tag(player.name)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("practicePlayerPicker")

                Button {
                    store.startPractice(
                        playerName: practicePlayerName,
                        kind: gameKind,
                        startingScore: startingScore,
                        doubleOut: doubleOut
                    )
                } label: {
                    Text("Start practice")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.win)
                .foregroundStyle(.black)
                .disabled(practicePlayerName.isEmpty)
                .accessibilityIdentifier("startPracticeButton")
            }
        }
    }

    private var matchMenu: some View {
        menuCard(title: "Match") {
            VStack(alignment: .leading, spacing: 12) {
                if gameKind.usesCountdown {
                    Picker("Start score", selection: $startingScore) {
                        Text("301").tag(301)
                        Text("501").tag(501)
                        Text("701").tag(701)
                    }
                    .accessibilityIdentifier("setupStartScorePicker")

                    Toggle("Double to win", isOn: $doubleOut)
                        .accessibilityIdentifier("setupDoubleOutToggle")
                }

                Picker("Best of", selection: $bestOf) {
                    ForEach(bestOfOptions, id: \.self) { value in
                        Text(value == 1 ? "1 game" : "Best of \(value)").tag(value)
                    }
                }
                .accessibilityIdentifier("setupBestOfPicker")

                Text(matchFooter)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func menuCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.gold)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var matchFooter: String {
        let games = bestOf == 1 ? "1 game" : "best of \(bestOf), first to \((bestOf / 2) + 1)"
        let playing = store.selectedPlayers.map(\.name).joined(separator: ", ")
        let lineup = playing.isEmpty ? "Select at least one player." : "Playing: \(playing)."
        if gameKind.usesCountdown {
            let finish = doubleOut ? "A double is needed to win." : "Any finish wins."
            return "\(lineup) \(gameKind.title) from \(startingScore). This match is \(games). \(finish)"
        }
        return "\(lineup) \(gameKind.title). This match is \(games)."
    }
}
