import Combine
import Foundation
import SwiftUI

@MainActor
final class GameStore: ObservableObject {
    @Published private(set) var engine: GameEngine
    @Published private(set) var league = LeagueBook()
    @Published private(set) var highScores = HighScoreBook()
    @Published private(set) var dartHistory = DartHistory()
    @Published var recordBreak: RecordBreak?
    @Published var isShowingSetup = true
    @Published private(set) var canContinueMatch = false
    private var highScoreUndoStack: [HighScoreBook] = []
    private var dartHistoryUndoStack: [DartHistory] = []
    @Published private(set) var roster: [RosterPlayer] = [
        RosterPlayer(name: "Player 1"),
        RosterPlayer(name: "Player 2")
    ]
    @Published var selectedPlayerIDs: Set<UUID> = []

    private let gameStorageKey = "darts.game.snapshot.v2"
    private let leagueStorageKey = "darts.league.book.v1"
    private let setupStorageKey = "darts.setup.players.v1"
    private let rosterStorageKey = "darts.roster.v1"
    private let selectedStorageKey = "darts.roster.selected.v1"
    private let highScoreStorageKey = "darts.highscores.v1"
    private let dartHistoryStorageKey = "darts.darts.history.v1"
    private let recordedMatchKey = "darts.league.recordedMatch.v1"
    private var recordedMatchID: UUID? = nil

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let resetForTesting = arguments.contains("--uitesting") || arguments.contains("--uitesting-setup")
        if resetForTesting {
            UserDefaults.standard.removeObject(forKey: gameStorageKey)
            UserDefaults.standard.removeObject(forKey: leagueStorageKey)
            UserDefaults.standard.removeObject(forKey: setupStorageKey)
            UserDefaults.standard.removeObject(forKey: rosterStorageKey)
            UserDefaults.standard.removeObject(forKey: selectedStorageKey)
            UserDefaults.standard.removeObject(forKey: highScoreStorageKey)
            UserDefaults.standard.removeObject(forKey: dartHistoryStorageKey)
            UserDefaults.standard.removeObject(forKey: "darts.game.snapshot.v1")
        }

        if let data = UserDefaults.standard.data(forKey: leagueStorageKey),
           let savedLeague = try? JSONDecoder().decode(LeagueBook.self, from: data) {
            league = savedLeague
        }
        if let data = UserDefaults.standard.data(forKey: highScoreStorageKey),
           let savedScores = try? JSONDecoder().decode(HighScoreBook.self, from: data) {
            highScores = savedScores
        }
        if let data = UserDefaults.standard.data(forKey: dartHistoryStorageKey),
           let savedDarts = try? JSONDecoder().decode(DartHistory.self, from: data) {
            dartHistory = savedDarts
        }
        if resetForTesting || arguments.contains("--uitesting-setup") {
            engine = GameEngine(players: [
                Player(name: "Player 1", remaining: 501),
                Player(name: "Player 2", remaining: 501)
            ])
            isShowingSetup = arguments.contains("--uitesting-setup")
            canContinueMatch = false
        } else if let data = UserDefaults.standard.data(forKey: gameStorageKey),
                  let snapshot = try? JSONDecoder().decode(GameSnapshot.self, from: data),
                  !snapshot.players.isEmpty {
            engine = GameEngine(snapshot: snapshot)
            // Open on the home menu. A saved match can be continued from there.
            isShowingSetup = true
            canContinueMatch = true
            rememberPlayers(snapshot.players.map(\.name))
            if case .matchWon = snapshot.phase,
               let savedID = UserDefaults.standard.string(forKey: recordedMatchKey) {
                recordedMatchID = UUID(uuidString: savedID)
            }
        } else {
            engine = GameEngine(players: [
                Player(name: "Player 1", remaining: 501),
                Player(name: "Player 2", remaining: 501)
            ])
            isShowingSetup = true
            canContinueMatch = false
        }

        loadRoster()
    }

    var players: [Player] { engine.players }
    var currentPlayer: Player? { engine.currentPlayer }
    var currentPlayerIndex: Int { engine.currentPlayerIndex }
    var visitDarts: [DartHit] { engine.visitDarts }
    var visitTotal: Int { engine.visitTotal }
    var phase: GamePhase { engine.phase }
    var settings: GameSettings { engine.settings }
    var statusMessage: String { engine.snapshot.statusMessage }
    var lastVisitTotal: Int? { engine.snapshot.lastVisitTotal }
    var lastVisitWasBust: Bool { engine.snapshot.lastVisitWasBust }
    var canUndo: Bool { engine.canUndo }
    var checkoutHint: String? { engine.checkoutHint }
    var dartsLeft: Int { engine.dartsLeft }
    var gamesToWin: Int { engine.gamesToWin }
    var matchScoreline: String { engine.matchScoreline }
    var isPractice: Bool { engine.settings.practice }
    /// After a visit, the same player throws again when nobody else is in the game.
    var continuesWithSamePlayer: Bool { engine.players.count == 1 }

    func recordDart(_ hit: DartHit) {
        let playerName = engine.currentPlayer?.name
        let dartsBefore = engine.visitDarts.count
        pushHighScoreUndo()
        let outcome = engine.recordDart(hit)
        if outcome != .ignored, let playerName {
            dartHistory.record(playerName: playerName, kind: engine.settings.kind, hit: hit)
        }
        if dartsBefore == 2 {
            considerThreeDartVisit(playerName: playerName)
        }
        persist()
    }

    var replaceableDart: DartHit? {
        guard engine.canReplaceLastDart, let last = engine.visitDarts.last, !last.isMiss else { return nil }
        return last
    }

    var shanghaiTarget: Int { engine.shanghaiTarget }

    func changeLastDart(to multiplier: DartMultiplier) {
        guard let last = replaceableDart, last.multiplier != multiplier else { return }
        guard !(last.segment == 25 && multiplier == .triple) else { return }
        engine.undo()
        if let previous = highScoreUndoStack.popLast() {
            highScores = previous
        }
        if let previousDarts = dartHistoryUndoStack.popLast() {
            dartHistory = previousDarts
        }
        recordBreak = nil
        recordDart(DartHit(segment: last.segment, multiplier: multiplier))
    }

    func recordManualVisit(total: Int, finishedOnDouble: Bool) {
        let playerName = engine.currentPlayer?.name
        pushHighScoreUndo()
        _ = engine.recordManualVisit(total: total, finishedOnDouble: finishedOnDouble)
        considerThreeDartVisit(playerName: playerName)
        persist()
    }

    func adjustRemaining(for playerID: UUID, to value: Int) {
        pushHighScoreUndo()
        engine.adjustRemaining(for: playerID, to: value)
        persist()
    }

    func adjustPoints(for playerID: UUID, to value: Int) {
        pushHighScoreUndo()
        engine.adjustPoints(for: playerID, to: value)
        persist()
    }

    func adjustClockTarget(for playerID: UUID, to value: Int) {
        pushHighScoreUndo()
        engine.adjustClockTarget(for: playerID, to: value)
        persist()
    }

    func resetCurrentMatch() {
        pushHighScoreUndo()
        engine.resetMatch()
        recordedMatchID = nil
        recordBreak = nil
        persist()
    }

    func endVisitEarly() {
        pushHighScoreUndo()
        engine.endVisitEarly()
        persist()
    }

    func confirmNextPlayer() {
        pushHighScoreUndo()
        engine.confirmNextPlayer()
        persist()
    }

    func startNextLeg() {
        pushHighScoreUndo()
        engine.startNextLeg()
        persist()
    }

    func undo() {
        engine.undo()
        if let previous = highScoreUndoStack.popLast() {
            highScores = previous
        }
        if let previousDarts = dartHistoryUndoStack.popLast() {
            dartHistory = previousDarts
        }
        recordBreak = nil
        persist()
    }

    func heatmap(for playerName: String, kind: GameKind?) -> DartHeatmap {
        DartHeatmap.make(from: dartHistory.darts, playerName: playerName, kind: kind)
    }

    var heatmapPlayerNames: [String] {
        dartHistory.playerNames(including: roster.map(\.name))
    }

    func dismissRecordBreak() {
        recordBreak = nil
        objectWillChange.send()
    }

    func bestThreeDartScore(for playerName: String) -> Int? {
        highScores.bestScore(for: playerName)
    }

    var selectedPlayers: [RosterPlayer] {
        roster.filter { selectedPlayerIDs.contains($0.id) }
    }

    var leagueStandings: [LeagueStanding] {
        league.standings(including: roster.map(\.name))
    }

    func removeRosterPlayer(id: UUID) {
        guard let player = roster.first(where: { $0.id == id }) else { return }
        roster.removeAll { $0.id == id }
        selectedPlayerIDs.remove(id)
        if let matchPlayer = engine.players.first(where: { $0.name == player.name }), engine.players.count > 1 {
            engine.removePlayer(id: matchPlayer.id)
        }
        persist()
    }

    func addRosterPlayer(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let player = RosterPlayer(name: uniqueRosterName(trimmed))
        roster.append(player)
        selectedPlayerIDs.insert(player.id)
        persistRoster()
        objectWillChange.send()
    }

    func setPlayerSelected(_ id: UUID, isSelected: Bool) {
        guard roster.contains(where: { $0.id == id }) else { return }
        if isSelected {
            selectedPlayerIDs.insert(id)
        } else {
            selectedPlayerIDs.remove(id)
        }
        persistRoster()
        objectWillChange.send()
    }

    func renameRosterPlayer(id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = roster.firstIndex(where: { $0.id == id }) else { return }
        let oldName = roster[index].name
        roster[index].name = uniqueRosterName(trimmed, excluding: id)
        renameLeagueHistory(from: oldName, to: roster[index].name)
        highScores.rename(from: oldName, to: roster[index].name)
        dartHistory.rename(from: oldName, to: roster[index].name)
        if let matchIndex = engine.players.firstIndex(where: { $0.name == oldName }) {
            engine.renamePlayer(id: engine.players[matchIndex].id, to: roster[index].name)
        }
        persist()
    }

    func addPlayer(name: String) {
        pushHighScoreUndo()
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let existing = roster.first(where: { $0.name.compare(trimmed, options: .caseInsensitive) == .orderedSame }) {
            if !engine.players.contains(where: { $0.name == existing.name }) {
                engine.addPlayer(name: existing.name)
            }
            selectedPlayerIDs.insert(existing.id)
        } else {
            let player = RosterPlayer(name: uniqueRosterName(trimmed))
            roster.append(player)
            selectedPlayerIDs.insert(player.id)
            engine.addPlayer(name: player.name)
        }
        persist()
    }

    func removePlayer(id: UUID) {
        pushHighScoreUndo()
        let name = engine.players.first(where: { $0.id == id })?.name
        engine.removePlayer(id: id)
        if let name, let rosterID = roster.first(where: { $0.name == name })?.id {
            selectedPlayerIDs.remove(rosterID)
        }
        persist()
    }

    func renamePlayer(id: UUID, to name: String) {
        pushHighScoreUndo()
        let oldName = engine.players.first(where: { $0.id == id })?.name
        engine.renamePlayer(id: id, to: name)
        if let oldName, let rosterID = roster.first(where: { $0.name == oldName })?.id {
            renameRosterPlayer(id: rosterID, to: name)
            return
        }
        persist()
    }

    func startMatch(kind: GameKind, startingScore: Int, doubleOut: Bool, bestOf: Int) {
        let names = selectedPlayers.map(\.name)
        guard !names.isEmpty else { return }

        recordedMatchID = nil
        engine.startMatch(
            players: names.map { Player(name: $0, remaining: startingScore) },
            settings: GameSettings(kind: kind, startingScore: startingScore, doubleOut: doubleOut, bestOf: bestOf)
        )
        isShowingSetup = false
        canContinueMatch = false
        persist()
    }

    /// One player throws the chosen game on their own. The result stays off the league table.
    func startPractice(playerName: String, kind: GameKind, startingScore: Int, doubleOut: Bool) {
        let trimmed = playerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, roster.contains(where: { $0.name == trimmed }) else { return }

        recordedMatchID = nil
        engine.startMatch(
            players: [Player(name: trimmed, remaining: startingScore)],
            settings: GameSettings(kind: kind, startingScore: startingScore, doubleOut: doubleOut, bestOf: 1, practice: true)
        )
        isShowingSetup = false
        canContinueMatch = false
        persist()
    }

    func practiceAgain() {
        guard engine.settings.practice, let name = engine.players.first?.name else { return }
        startPractice(
            playerName: name,
            kind: engine.settings.kind,
            startingScore: engine.settings.startingScore,
            doubleOut: engine.settings.doubleOut
        )
    }

    func continueMatch() {
        guard canContinueMatch else { return }
        isShowingSetup = false
        objectWillChange.send()
    }

    func returnToHome() {
        rememberPlayers(engine.players.map(\.name))
        isShowingSetup = true
        canContinueMatch = true
        persist()
    }

    func showSetupForNewMatch() {
        recordedMatchID = nil
        rememberPlayers(engine.players.map(\.name))
        isShowingSetup = true
        canContinueMatch = false
        persistRoster()
        UserDefaults.standard.removeObject(forKey: gameStorageKey)
        UserDefaults.standard.removeObject(forKey: recordedMatchKey)
        objectWillChange.send()
    }

    private func persist() {
        syncLeague()
        if let data = try? JSONEncoder().encode(engine.snapshot) {
            UserDefaults.standard.set(data, forKey: gameStorageKey)
        }
        if let data = try? JSONEncoder().encode(league) {
            UserDefaults.standard.set(data, forKey: leagueStorageKey)
        }
        if let data = try? JSONEncoder().encode(highScores) {
            UserDefaults.standard.set(data, forKey: highScoreStorageKey)
        }
        if let data = try? JSONEncoder().encode(dartHistory) {
            UserDefaults.standard.set(data, forKey: dartHistoryStorageKey)
        }
        persistRoster()
        if let recordedMatchID {
            UserDefaults.standard.set(recordedMatchID.uuidString, forKey: recordedMatchKey)
        } else {
            UserDefaults.standard.removeObject(forKey: recordedMatchKey)
        }
        objectWillChange.send()
    }

    private func persistRoster() {
        if let data = try? JSONEncoder().encode(roster) {
            UserDefaults.standard.set(data, forKey: rosterStorageKey)
        }
        UserDefaults.standard.set(selectedPlayerIDs.map(\.uuidString), forKey: selectedStorageKey)
        UserDefaults.standard.set(roster.map(\.name), forKey: setupStorageKey)
    }

    private func loadRoster() {
        if let data = UserDefaults.standard.data(forKey: rosterStorageKey),
           let saved = try? JSONDecoder().decode([RosterPlayer].self, from: data),
           !saved.isEmpty {
            roster = saved
        } else if let savedPlayers = UserDefaults.standard.stringArray(forKey: setupStorageKey), !savedPlayers.isEmpty {
            roster = savedPlayers.map { RosterPlayer(name: $0) }
        }

        if let savedIDs = UserDefaults.standard.stringArray(forKey: selectedStorageKey) {
            let ids = Set(savedIDs.compactMap(UUID.init(uuidString:)))
            selectedPlayerIDs = ids.intersection(Set(roster.map(\.id)))
        }
        if selectedPlayerIDs.isEmpty {
            selectedPlayerIDs = Set(roster.map(\.id))
        }
    }

    private func rememberPlayers(_ names: [String]) {
        for name in names {
            if !roster.contains(where: { $0.name == name }) {
                roster.append(RosterPlayer(name: name))
            }
        }
        let playing = Set(roster.filter { names.contains($0.name) }.map(\.id))
        if !playing.isEmpty {
            selectedPlayerIDs = playing
        }
    }

    private func uniqueRosterName(_ name: String, excluding id: UUID? = nil) -> String {
        let existing = Set(roster.filter { $0.id != id }.map(\.name))
        if !existing.contains(name) { return name }
        var suffix = 2
        while existing.contains("\(name) \(suffix)") {
            suffix += 1
        }
        return "\(name) \(suffix)"
    }

    private func renameLeagueHistory(from oldName: String, to newName: String) {
        guard oldName != newName else { return }
        for index in league.matches.indices {
            if league.matches[index].winnerName == oldName {
                league.matches[index].winnerName = newName
            }
            for scoreIndex in league.matches[index].scores.indices where league.matches[index].scores[scoreIndex].playerName == oldName {
                league.matches[index].scores[scoreIndex].playerName = newName
            }
        }
    }

    private func pushHighScoreUndo() {
        highScoreUndoStack.append(highScores)
        dartHistoryUndoStack.append(dartHistory)
        if highScoreUndoStack.count > 200 {
            highScoreUndoStack.removeFirst(highScoreUndoStack.count - 200)
            dartHistoryUndoStack.removeFirst(dartHistoryUndoStack.count - 200)
        }
    }

    private func considerThreeDartVisit(playerName: String?) {
        guard engine.settings.kind.tracksThreeDartRecord,
              let playerName,
              !engine.snapshot.lastVisitWasBust,
              let total = engine.snapshot.lastVisitTotal else { return }
        let previous = highScores.bestScore(for: playerName)
        if highScores.consider(playerName: playerName, visitTotal: total), let previous {
            recordBreak = RecordBreak(playerName: playerName, score: total, previousScore: previous)
        }
    }

    private func syncLeague() {
        if engine.settings.practice {
            if let recordedMatchID {
                league.remove(id: recordedMatchID)
                self.recordedMatchID = nil
            }
            return
        }
        if case .matchWon(let winnerID) = engine.phase {
            guard recordedMatchID == nil else { return }
            let winnerName = engine.players.first(where: { $0.id == winnerID })?.name ?? "Winner"
            let record = MatchRecord(
                id: UUID(),
                date: Date(),
                bestOf: engine.settings.bestOf,
                doubleOut: engine.settings.doubleOut,
                startingScore: engine.settings.startingScore,
                winnerName: winnerName,
                scores: engine.players.map { MatchGameScore(playerName: $0.name, gamesWon: $0.legsWon) },
                gameKind: engine.settings.kind
            )
            league.record(record)
            recordedMatchID = record.id
        } else if let recordedMatchID {
            league.remove(id: recordedMatchID)
            self.recordedMatchID = nil
        }
    }
}
