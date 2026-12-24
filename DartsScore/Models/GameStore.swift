import Combine
import Foundation
import SwiftUI

@MainActor
final class GameStore: ObservableObject {
    @Published private(set) var engine: GameEngine
    @Published private(set) var league = LeagueBook()
    @Published var isShowingSetup = true
    @Published var setupPlayers: [String] = ["Player 1", "Player 2"]

    private let gameStorageKey = "darts.game.snapshot.v2"
    private let leagueStorageKey = "darts.league.book.v1"
    private let setupStorageKey = "darts.setup.players.v1"
    private let recordedMatchKey = "darts.league.recordedMatch.v1"
    private var recordedMatchID: UUID?

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let resetForTesting = arguments.contains("--uitesting") || arguments.contains("--uitesting-setup")
        if resetForTesting {
            UserDefaults.standard.removeObject(forKey: gameStorageKey)
            UserDefaults.standard.removeObject(forKey: leagueStorageKey)
            UserDefaults.standard.removeObject(forKey: setupStorageKey)
            UserDefaults.standard.removeObject(forKey: "darts.game.snapshot.v1")
        }

        if let data = UserDefaults.standard.data(forKey: leagueStorageKey),
           let savedLeague = try? JSONDecoder().decode(LeagueBook.self, from: data) {
            league = savedLeague
        }

        if let savedPlayers = UserDefaults.standard.stringArray(forKey: setupStorageKey), savedPlayers.count >= 1 {
            setupPlayers = savedPlayers
        }

        if resetForTesting || arguments.contains("--uitesting-setup") {
            engine = GameEngine(players: [
                Player(name: "Player 1", remaining: 501),
                Player(name: "Player 2", remaining: 501)
            ])
            isShowingSetup = arguments.contains("--uitesting-setup")
        } else if let data = UserDefaults.standard.data(forKey: gameStorageKey),
                  let snapshot = try? JSONDecoder().decode(GameSnapshot.self, from: data),
                  !snapshot.players.isEmpty {
            engine = GameEngine(snapshot: snapshot)
            isShowingSetup = false
            setupPlayers = snapshot.players.map(\.name)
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
        }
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

    func recordDart(_ hit: DartHit) {
        _ = engine.recordDart(hit)
        persist()
    }

    func recordManualVisit(total: Int, finishedOnDouble: Bool) {
        _ = engine.recordManualVisit(total: total, finishedOnDouble: finishedOnDouble)
        persist()
    }

    func adjustRemaining(for playerID: UUID, to value: Int) {
        engine.adjustRemaining(for: playerID, to: value)
        persist()
    }

    func endVisitEarly() {
        engine.endVisitEarly()
        persist()
    }

    func confirmNextPlayer() {
        engine.confirmNextPlayer()
        persist()
    }

    func startNextLeg() {
        engine.startNextLeg()
        persist()
    }

    func undo() {
        engine.undo()
        persist()
    }

    func addPlayer(name: String) {
        engine.addPlayer(name: name)
        persist()
    }

    func removePlayer(id: UUID) {
        engine.removePlayer(id: id)
        persist()
    }

    func renamePlayer(id: UUID, to name: String) {
        engine.renamePlayer(id: id, to: name)
        persist()
    }

    func startMatch(playerNames: [String], startingScore: Int, doubleOut: Bool, bestOf: Int) {
        let names = playerNames
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard names.count >= 1 else { return }

        setupPlayers = names
        recordedMatchID = nil
        engine.startMatch(
            players: names.map { Player(name: $0, remaining: startingScore) },
            settings: GameSettings(startingScore: startingScore, doubleOut: doubleOut, bestOf: bestOf)
        )
        isShowingSetup = false
        persist()
    }

    func showSetupForNewMatch() {
        recordedMatchID = nil
        setupPlayers = engine.players.map(\.name)
        isShowingSetup = true
        persistSetupPlayers()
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
        persistSetupPlayers()
        if let recordedMatchID {
            UserDefaults.standard.set(recordedMatchID.uuidString, forKey: recordedMatchKey)
        } else {
            UserDefaults.standard.removeObject(forKey: recordedMatchKey)
        }
        objectWillChange.send()
    }

    private func persistSetupPlayers() {
        UserDefaults.standard.set(setupPlayers, forKey: setupStorageKey)
    }

    private func syncLeague() {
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
                scores: engine.players.map { MatchGameScore(playerName: $0.name, gamesWon: $0.legsWon) }
            )
            league.record(record)
            recordedMatchID = record.id
        } else if let recordedMatchID {
            league.remove(id: recordedMatchID)
            self.recordedMatchID = nil
        }
    }
}
