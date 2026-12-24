import Foundation

enum GamePhase: Equatable, Codable {
    case throwing
    case visitComplete
    case legWon(winnerID: UUID)
    case matchWon(winnerID: UUID)
}

enum DartOutcome: Equatable {
    case recorded
    case bust
    case checkout
    case ignored
}

struct GameSettings: Equatable, Codable {
    var startingScore: Int
    var doubleOut: Bool
    var bestOf: Int

    private enum CodingKeys: String, CodingKey {
        case startingScore
        case doubleOut
        case bestOf
    }

    static let standard = GameSettings(startingScore: 501, doubleOut: true, bestOf: 1)

    var gamesToWin: Int {
        max(1, (max(bestOf, 1) / 2) + 1)
    }

    init(startingScore: Int, doubleOut: Bool, bestOf: Int = 1) {
        self.startingScore = startingScore
        self.doubleOut = doubleOut
        self.bestOf = max(1, bestOf)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        startingScore = try container.decode(Int.self, forKey: .startingScore)
        doubleOut = try container.decode(Bool.self, forKey: .doubleOut)
        bestOf = try container.decodeIfPresent(Int.self, forKey: .bestOf) ?? 1
    }
}

struct GameSnapshot: Equatable, Codable {
    var players: [Player]
    var currentPlayerIndex: Int
    var startingPlayerIndex: Int
    var visitDarts: [DartHit]
    var visitStartRemaining: Int
    var phase: GamePhase
    var settings: GameSettings
    var lastVisitTotal: Int?
    var lastVisitWasBust: Bool
    var statusMessage: String
}

struct GameEngine: Equatable {
    private(set) var snapshot: GameSnapshot
    private var history: [GameSnapshot] = []

    init(players: [Player], settings: GameSettings = .standard, startingPlayerIndex: Int = 0) {
        let prepared = players.map { player -> Player in
            var copy = player
            copy.remaining = settings.startingScore
            return copy
        }
        let index = prepared.isEmpty ? 0 : min(max(startingPlayerIndex, 0), prepared.count - 1)
        snapshot = GameSnapshot(
            players: prepared,
            currentPlayerIndex: index,
            startingPlayerIndex: index,
            visitDarts: [],
            visitStartRemaining: prepared.isEmpty ? settings.startingScore : prepared[index].remaining,
            phase: .throwing,
            settings: settings,
            lastVisitTotal: nil,
            lastVisitWasBust: false,
            statusMessage: prepared.isEmpty ? "Add a player to start" : "\(prepared[index].name) to throw"
        )
    }

    init(snapshot: GameSnapshot) {
        self.snapshot = snapshot
    }

    var players: [Player] { snapshot.players }
    var currentPlayerIndex: Int { snapshot.currentPlayerIndex }
    var visitDarts: [DartHit] { snapshot.visitDarts }
    var phase: GamePhase { snapshot.phase }
    var settings: GameSettings { snapshot.settings }
    var canUndo: Bool { !history.isEmpty }
    var gamesToWin: Int { snapshot.settings.gamesToWin }

    var matchScoreline: String {
        snapshot.players
            .map { "\($0.name) \($0.legsWon)" }
            .joined(separator: " – ")
    }

    var currentPlayer: Player? {
        guard snapshot.players.indices.contains(snapshot.currentPlayerIndex) else { return nil }
        return snapshot.players[snapshot.currentPlayerIndex]
    }

    var visitTotal: Int {
        snapshot.visitDarts.reduce(0) { $0 + $1.points }
    }

    var dartsLeft: Int {
        max(0, 3 - snapshot.visitDarts.count)
    }

    var checkoutHint: String? {
        guard let player = currentPlayer, snapshot.phase == .throwing else { return nil }
        return CheckoutSuggester.suggestion(
            remaining: player.remaining,
            dartsLeft: dartsLeft,
            doubleOut: snapshot.settings.doubleOut
        )
    }

    mutating func recordDart(_ hit: DartHit) -> DartOutcome {
        guard snapshot.phase == .throwing, currentPlayer != nil else { return .ignored }
        guard snapshot.visitDarts.count < 3 else { return .ignored }

        pushHistory()
        snapshot.visitDarts.append(hit)
        applyCurrentVisit()
        return outcomeAfterApplyingVisit()
    }

    mutating func recordManualVisit(total: Int, finishedOnDouble: Bool) -> DartOutcome {
        guard snapshot.phase == .throwing, let player = currentPlayer else { return .ignored }
        let clamped = max(0, min(total, 180))
        pushHistory()

        snapshot.visitDarts = []
        snapshot.lastVisitTotal = clamped
        snapshot.lastVisitWasBust = false

        let remaining = player.remaining - clamped
        if remaining < 0 || (snapshot.settings.doubleOut && remaining == 1) {
            bustVisit(reason: "Bust — score stays at \(player.remaining)")
            return .bust
        }
        if remaining == 0 {
            if snapshot.settings.doubleOut && !finishedOnDouble {
                bustVisit(reason: "Bust — checkout must finish on a double")
                return .bust
            }
            finishGame(for: player.id)
            return .checkout
        }

        snapshot.players[snapshot.currentPlayerIndex].remaining = remaining
        snapshot.lastVisitWasBust = false
        snapshot.phase = .visitComplete
        snapshot.statusMessage = "\(player.name) scored \(clamped), now \(remaining)"
        return .recorded
    }

    mutating func adjustRemaining(for playerID: UUID, to value: Int) {
        guard let index = snapshot.players.firstIndex(where: { $0.id == playerID }) else { return }
        pushHistory()
        let clamped = max(0, value)
        snapshot.players[index].remaining = clamped
        if index == snapshot.currentPlayerIndex, snapshot.phase == .throwing {
            snapshot.visitStartRemaining = clamped
            snapshot.visitDarts = []
        }
        snapshot.statusMessage = "\(snapshot.players[index].name) set to \(clamped)"
        if clamped == 0 {
            snapshot.currentPlayerIndex = index
            finishGame(for: playerID)
        }
    }

    mutating func endVisitEarly() {
        guard snapshot.phase == .throwing, currentPlayer != nil else { return }
        guard !snapshot.visitDarts.isEmpty else {
            advanceToNextPlayer()
            return
        }
        pushHistory()
        snapshot.phase = .visitComplete
        if let player = currentPlayer {
            snapshot.statusMessage = "\(player.name) scored \(visitTotal), now \(player.remaining)"
        }
    }

    mutating func confirmNextPlayer() {
        guard snapshot.phase == .visitComplete else { return }
        pushHistory()
        advanceToNextPlayer()
    }

    mutating func startNextLeg() {
        guard case .legWon = snapshot.phase else { return }
        pushHistory()
        let nextStart = snapshot.players.isEmpty ? 0 : (snapshot.startingPlayerIndex + 1) % snapshot.players.count
        snapshot.startingPlayerIndex = nextStart
        snapshot.currentPlayerIndex = nextStart
        for index in snapshot.players.indices {
            snapshot.players[index].remaining = snapshot.settings.startingScore
        }
        snapshot.visitDarts = []
        snapshot.visitStartRemaining = snapshot.settings.startingScore
        snapshot.phase = .throwing
        snapshot.lastVisitTotal = nil
        snapshot.lastVisitWasBust = false
        if let player = currentPlayer {
            snapshot.statusMessage = "New game — \(player.name) to throw"
        }
    }

    mutating func undo() {
        guard let previous = history.popLast() else { return }
        snapshot = previous
    }

    mutating func addPlayer(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        pushHistory()
        let player = Player(name: uniqueName(trimmed), remaining: snapshot.settings.startingScore)
        snapshot.players.append(player)
        if snapshot.players.count == 1 {
            snapshot.currentPlayerIndex = 0
            snapshot.startingPlayerIndex = 0
            snapshot.visitStartRemaining = player.remaining
            snapshot.phase = .throwing
            snapshot.statusMessage = "\(player.name) to throw"
        }
    }

    mutating func removePlayer(id: UUID) {
        guard snapshot.players.count > 1 else { return }
        guard let index = snapshot.players.firstIndex(where: { $0.id == id }) else { return }
        pushHistory()

        let removingCurrent = index == snapshot.currentPlayerIndex
        snapshot.players.remove(at: index)

        if snapshot.startingPlayerIndex >= snapshot.players.count {
            snapshot.startingPlayerIndex = 0
        } else if index < snapshot.startingPlayerIndex {
            snapshot.startingPlayerIndex -= 1
        }

        if snapshot.currentPlayerIndex >= snapshot.players.count {
            snapshot.currentPlayerIndex = 0
        } else if index < snapshot.currentPlayerIndex {
            snapshot.currentPlayerIndex -= 1
        }

        if removingCurrent {
            snapshot.visitDarts = []
            snapshot.phase = .throwing
            if let player = currentPlayer {
                snapshot.visitStartRemaining = player.remaining
                snapshot.statusMessage = "\(player.name) to throw"
            }
        }
    }

    mutating func renamePlayer(id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = snapshot.players.firstIndex(where: { $0.id == id }) else { return }
        pushHistory()
        snapshot.players[index].name = trimmed
    }

    mutating func resetMatch(settings: GameSettings? = nil) {
        pushHistory()
        if let settings {
            snapshot.settings = settings
        }
        for index in snapshot.players.indices {
            snapshot.players[index].remaining = snapshot.settings.startingScore
            snapshot.players[index].legsWon = 0
        }
        snapshot.currentPlayerIndex = 0
        snapshot.startingPlayerIndex = 0
        snapshot.visitDarts = []
        snapshot.visitStartRemaining = snapshot.settings.startingScore
        snapshot.phase = .throwing
        snapshot.lastVisitTotal = nil
        snapshot.lastVisitWasBust = false
        snapshot.statusMessage = currentPlayer.map { "\($0.name) to throw" } ?? "Add a player to start"
    }

    mutating func startMatch(players: [Player], settings: GameSettings) {
        history.removeAll()
        self = GameEngine(players: players, settings: settings)
    }

    mutating func replaceSnapshot(_ snapshot: GameSnapshot) {
        history.removeAll()
        self.snapshot = snapshot
    }

    private mutating func applyCurrentVisit() {
        guard let player = currentPlayer else { return }
        let total = visitTotal
        let remaining = snapshot.visitStartRemaining - total
        snapshot.lastVisitTotal = total

        if remaining < 0 || (snapshot.settings.doubleOut && remaining == 1) {
            bustVisit(reason: "Bust — score stays at \(snapshot.visitStartRemaining)")
            return
        }

        if remaining == 0 {
            let last = snapshot.visitDarts.last
            if snapshot.settings.doubleOut && last?.isDouble != true {
                bustVisit(reason: "Bust — checkout must finish on a double")
                return
            }
            snapshot.players[snapshot.currentPlayerIndex].remaining = 0
            finishGame(for: player.id)
            return
        }

        snapshot.players[snapshot.currentPlayerIndex].remaining = remaining
        snapshot.lastVisitWasBust = false
        if snapshot.visitDarts.count == 3 {
            snapshot.phase = .visitComplete
            snapshot.statusMessage = "\(player.name) scored \(total), now \(remaining)"
        } else if let last = snapshot.visitDarts.last {
            snapshot.statusMessage = "\(player.name) hit \(last.spokenLabel)"
        }
    }

    private mutating func bustVisit(reason: String) {
        snapshot.players[snapshot.currentPlayerIndex].remaining = snapshot.visitStartRemaining
        snapshot.lastVisitWasBust = true
        snapshot.phase = .visitComplete
        snapshot.statusMessage = reason
    }

    private mutating func finishGame(for playerID: UUID) {
        guard let index = snapshot.players.firstIndex(where: { $0.id == playerID }) else { return }
        snapshot.players[index].remaining = 0
        snapshot.players[index].legsWon += 1
        snapshot.lastVisitWasBust = false
        let winner = snapshot.players[index]
        if winner.legsWon >= snapshot.settings.gamesToWin {
            snapshot.phase = .matchWon(winnerID: winner.id)
            snapshot.statusMessage = "\(winner.name) wins the match"
        } else {
            snapshot.phase = .legWon(winnerID: winner.id)
            snapshot.statusMessage = "\(winner.name) wins the game"
        }
    }

    private mutating func advanceToNextPlayer() {
        guard !snapshot.players.isEmpty else { return }
        snapshot.currentPlayerIndex = (snapshot.currentPlayerIndex + 1) % snapshot.players.count
        snapshot.visitDarts = []
        snapshot.lastVisitTotal = nil
        snapshot.lastVisitWasBust = false
        snapshot.phase = .throwing
        if let player = currentPlayer {
            snapshot.visitStartRemaining = player.remaining
            snapshot.statusMessage = "\(player.name) to throw"
        }
    }

    private func outcomeAfterApplyingVisit() -> DartOutcome {
        if snapshot.lastVisitWasBust { return .bust }
        if case .legWon = snapshot.phase { return .checkout }
        if case .matchWon = snapshot.phase { return .checkout }
        return .recorded
    }

    private mutating func pushHistory() {
        history.append(snapshot)
        if history.count > 200 {
            history.removeFirst(history.count - 200)
        }
    }

    private func uniqueName(_ name: String) -> String {
        let existing = Set(snapshot.players.map(\.name))
        if !existing.contains(name) { return name }
        var suffix = 2
        while existing.contains("\(name) \(suffix)") {
            suffix += 1
        }
        return "\(name) \(suffix)"
    }
}
