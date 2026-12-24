import Combine
import Foundation
import SwiftUI

@MainActor
final class GameStore: ObservableObject {
    @Published private(set) var engine: GameEngine

    private let storageKey = "darts.game.snapshot.v1"

    init() {
        let resetForTesting = ProcessInfo.processInfo.arguments.contains("--uitesting")
        if resetForTesting {
            UserDefaults.standard.removeObject(forKey: storageKey)
        }
        if !resetForTesting,
           let data = UserDefaults.standard.data(forKey: storageKey),
           let snapshot = try? JSONDecoder().decode(GameSnapshot.self, from: data),
           !snapshot.players.isEmpty {
            engine = GameEngine(snapshot: snapshot)
        } else {
            engine = GameEngine(players: [
                Player(name: "Player 1", remaining: 501),
                Player(name: "Player 2", remaining: 501)
            ])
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

    func resetMatch(startingScore: Int, doubleOut: Bool) {
        engine.resetMatch(settings: GameSettings(startingScore: startingScore, doubleOut: doubleOut))
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(engine.snapshot) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        objectWillChange.send()
    }
}
