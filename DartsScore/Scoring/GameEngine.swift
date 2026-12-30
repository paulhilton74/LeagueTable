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
    var kind: GameKind
    var startingScore: Int
    var doubleOut: Bool
    var bestOf: Int
    /// Solo practice. A finished practice game is not written to the league table.
    var practice: Bool

    private enum CodingKeys: String, CodingKey {
        case kind
        case startingScore
        case doubleOut
        case bestOf
        case practice
    }

    static let standard = GameSettings(startingScore: 501, doubleOut: true, bestOf: 1)

    var gamesToWin: Int {
        max(1, (max(bestOf, 1) / 2) + 1)
    }

    init(kind: GameKind = .x01, startingScore: Int, doubleOut: Bool, bestOf: Int = 1, practice: Bool = false) {
        self.kind = kind
        self.startingScore = startingScore
        self.doubleOut = doubleOut
        self.bestOf = max(1, bestOf)
        self.practice = practice
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = try container.decodeIfPresent(GameKind.self, forKey: .kind) ?? .x01
        startingScore = try container.decode(Int.self, forKey: .startingScore)
        doubleOut = try container.decode(Bool.self, forKey: .doubleOut)
        bestOf = try container.decodeIfPresent(Int.self, forKey: .bestOf) ?? 1
        practice = try container.decodeIfPresent(Bool.self, forKey: .practice) ?? false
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
    var round: Int
    var visitPoints: Int

    init(
        players: [Player],
        currentPlayerIndex: Int,
        startingPlayerIndex: Int,
        visitDarts: [DartHit],
        visitStartRemaining: Int,
        phase: GamePhase,
        settings: GameSettings,
        lastVisitTotal: Int?,
        lastVisitWasBust: Bool,
        statusMessage: String,
        round: Int = 1,
        visitPoints: Int = 0
    ) {
        self.players = players
        self.currentPlayerIndex = currentPlayerIndex
        self.startingPlayerIndex = startingPlayerIndex
        self.visitDarts = visitDarts
        self.visitStartRemaining = visitStartRemaining
        self.phase = phase
        self.settings = settings
        self.lastVisitTotal = lastVisitTotal
        self.lastVisitWasBust = lastVisitWasBust
        self.statusMessage = statusMessage
        self.round = round
        self.visitPoints = visitPoints
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        players = try container.decode([Player].self, forKey: .players)
        currentPlayerIndex = try container.decode(Int.self, forKey: .currentPlayerIndex)
        startingPlayerIndex = try container.decode(Int.self, forKey: .startingPlayerIndex)
        visitDarts = try container.decode([DartHit].self, forKey: .visitDarts)
        visitStartRemaining = try container.decode(Int.self, forKey: .visitStartRemaining)
        phase = try container.decode(GamePhase.self, forKey: .phase)
        settings = try container.decode(GameSettings.self, forKey: .settings)
        lastVisitTotal = try container.decodeIfPresent(Int.self, forKey: .lastVisitTotal)
        lastVisitWasBust = try container.decode(Bool.self, forKey: .lastVisitWasBust)
        statusMessage = try container.decode(String.self, forKey: .statusMessage)
        round = try container.decodeIfPresent(Int.self, forKey: .round) ?? 1
        visitPoints = try container.decodeIfPresent(Int.self, forKey: .visitPoints) ?? 0
    }
}

struct GameEngine: Equatable {
    private(set) var snapshot: GameSnapshot
    private var history: [GameSnapshot] = []

    init(players: [Player], settings: GameSettings = .standard, startingPlayerIndex: Int = 0) {
        let prepared = players.map { Self.preparedPlayer($0, settings: settings) }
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
            statusMessage: prepared.isEmpty ? "Add a player to start" : Self.turnMessage(for: prepared[index], settings: settings, round: 1),
            round: 1,
            visitPoints: 0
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
        if snapshot.settings.kind == .x01 {
            return snapshot.visitDarts.reduce(0) { $0 + $1.points }
        }
        return snapshot.visitPoints
    }

    var shanghaiTarget: Int {
        min(max(snapshot.round, 1), 20)
    }

    var dartsLeft: Int {
        max(0, 3 - snapshot.visitDarts.count)
    }

    var checkoutHint: String? {
        guard snapshot.settings.kind == .x01, let player = currentPlayer, snapshot.phase == .throwing else { return nil }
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
        switch snapshot.settings.kind {
        case .x01:
            applyCurrentVisit()
        case .aroundTheClock:
            applyAroundTheClock(hit)
        case .cricket:
            applyCricket(hit)
        case .shanghai:
            applyShanghai(hit)
        case .countUp:
            applyCountUp(hit)
        }
        return outcomeAfterApplyingVisit()
    }

    mutating func recordManualVisit(total: Int, finishedOnDouble: Bool) -> DartOutcome {
        guard snapshot.settings.kind == .x01 else { return .ignored }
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
        guard snapshot.settings.kind == .x01 else { return }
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

    mutating func adjustPoints(for playerID: UUID, to value: Int) {
        guard snapshot.settings.kind != .x01, snapshot.settings.kind != .aroundTheClock else { return }
        guard let index = snapshot.players.firstIndex(where: { $0.id == playerID }) else { return }
        pushHistory()
        let clamped = max(0, value)
        snapshot.players[index].points = clamped
        snapshot.statusMessage = "\(snapshot.players[index].name) set to \(clamped)"
    }

    mutating func adjustClockTarget(for playerID: UUID, to value: Int) {
        guard snapshot.settings.kind == .aroundTheClock else { return }
        guard let index = snapshot.players.firstIndex(where: { $0.id == playerID }) else { return }
        pushHistory()
        let target = value >= 25 ? 25 : min(20, max(1, value))
        snapshot.players[index].clockTarget = target
        let label = target >= 25 ? "Bull" : "\(target)"
        snapshot.statusMessage = "\(snapshot.players[index].name) aiming at \(label)"
    }

    mutating func endVisitEarly() {
        guard snapshot.phase == .throwing, currentPlayer != nil else { return }
        pushHistory()
        guard !snapshot.visitDarts.isEmpty else {
            advanceToNextPlayer()
            return
        }
        snapshot.phase = .visitComplete
        snapshot.lastVisitTotal = visitTotal
        if let player = currentPlayer {
            snapshot.statusMessage = visitFinishedMessage(for: player)
        }
        finishRoundGameIfNeeded()
    }

    /// Calls the visit a bust: its darts stop counting and the next player throws.
    mutating func bustAndAdvance() {
        guard snapshot.settings.kind == .x01, snapshot.phase == .throwing, let player = currentPlayer else { return }
        pushHistory()
        let restored = snapshot.visitStartRemaining
        snapshot.players[snapshot.currentPlayerIndex].remaining = restored
        advanceToNextPlayer()
        snapshot.statusMessage = "\(player.name) bust, stays on \(restored). \(snapshot.statusMessage)"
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
            snapshot.players[index] = Self.preparedPlayer(snapshot.players[index], settings: snapshot.settings, keepLegs: true)
        }
        snapshot.visitDarts = []
        snapshot.visitStartRemaining = snapshot.settings.startingScore
        snapshot.visitPoints = 0
        snapshot.round = 1
        snapshot.phase = .throwing
        snapshot.lastVisitTotal = nil
        snapshot.lastVisitWasBust = false
        if let player = currentPlayer {
            snapshot.statusMessage = "New game — \(Self.turnMessage(for: player, settings: snapshot.settings, round: 1))"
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
        let player = Self.preparedPlayer(Player(name: uniqueName(trimmed), remaining: snapshot.settings.startingScore), settings: snapshot.settings)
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
            snapshot.players[index] = Self.preparedPlayer(snapshot.players[index], settings: snapshot.settings)
            snapshot.players[index].legsWon = 0
        }
        snapshot.currentPlayerIndex = 0
        snapshot.startingPlayerIndex = 0
        snapshot.visitDarts = []
        snapshot.visitStartRemaining = snapshot.settings.startingScore
        snapshot.visitPoints = 0
        snapshot.round = 1
        snapshot.phase = .throwing
        snapshot.lastVisitTotal = nil
        snapshot.lastVisitWasBust = false
        snapshot.statusMessage = currentPlayer.map { Self.turnMessage(for: $0, settings: snapshot.settings, round: 1) } ?? "Add a player to start"
    }

    mutating func startMatch(players: [Player], settings: GameSettings) {
        history.removeAll()
        self = GameEngine(players: players, settings: settings)
    }

    mutating func replaceSnapshot(_ snapshot: GameSnapshot) {
        history.removeAll()
        self.snapshot = snapshot
    }

    mutating func replaceClockTarget(_ target: Int) {
        guard snapshot.players.indices.contains(snapshot.currentPlayerIndex) else { return }
        snapshot.players[snapshot.currentPlayerIndex].clockTarget = target
    }

    private mutating func applyAroundTheClock(_ hit: DartHit) {
        guard let player = currentPlayer else { return }
        let target = player.clockTarget
        let hitTarget = !hit.isMiss && ((target >= 25 && hit.segment == 25) || hit.segment == target)
        if hitTarget {
            if target >= 25 {
                snapshot.visitPoints += 1
                snapshot.lastVisitTotal = snapshot.visitPoints
                finishGame(for: player.id)
                return
            }
            snapshot.players[snapshot.currentPlayerIndex].clockTarget = target == 20 ? 25 : target + 1
            snapshot.visitPoints += 1
        }
        snapshot.lastVisitTotal = snapshot.visitPoints
        finishVisitOrContinue(hit: hit, playerName: player.name)
    }

    private mutating func applyCricket(_ hit: DartHit) {
        guard let player = currentPlayer else { return }
        if let scored = CricketBoard.marks(for: hit) {
            applyCricketMarks(number: scored.number, marks: scored.marks)
        }
        snapshot.lastVisitTotal = snapshot.visitPoints
        if cricketWinnerID() == player.id {
            finishGame(for: player.id)
            return
        }
        finishVisitOrContinue(hit: hit, playerName: player.name)
    }

    private mutating func applyCricketMarks(number: Int, marks: Int) {
        let index = snapshot.currentPlayerIndex
        let key = String(number)
        let current = snapshot.players[index].cricketMarks(for: number)
        let openMarks = max(0, 3 - current)
        let closing = min(openMarks, marks)
        let extra = marks - closing
        snapshot.players[index].cricketMarkCounts[key] = current + closing
        let opponentsOpen = snapshot.players.indices.contains { opponent in
            opponent != index && snapshot.players[opponent].cricketMarks(for: number) < 3
        }
        if extra > 0, opponentsOpen {
            let scored = extra * CricketBoard.value(for: number)
            snapshot.players[index].points += scored
            snapshot.visitPoints += scored
        }
    }

    private func cricketWinnerID() -> UUID? {
        guard let player = currentPlayer, player.hasClosedCricket else { return nil }
        let othersBest = snapshot.players.filter { $0.id != player.id }.map(\.points).max() ?? 0
        return player.points >= othersBest ? player.id : nil
    }

    private mutating func applyShanghai(_ hit: DartHit) {
        guard let player = currentPlayer else { return }
        let target = shanghaiTarget
        if !hit.isMiss, hit.segment == target {
            snapshot.players[snapshot.currentPlayerIndex].points += hit.points
            snapshot.visitPoints += hit.points
        }
        snapshot.lastVisitTotal = snapshot.visitPoints
        if isShanghaiVisit(target: target) {
            finishGame(for: player.id)
            return
        }
        finishVisitOrContinue(hit: hit, playerName: player.name)
        finishRoundGameIfNeeded()
    }

    private func isShanghaiVisit(target: Int) -> Bool {
        let hits = snapshot.visitDarts.filter { !$0.isMiss && $0.segment == target }
        let multipliers = Set(hits.map(\.multiplier))
        return multipliers.contains(.single) && multipliers.contains(.double) && multipliers.contains(.triple)
    }

    private mutating func applyCountUp(_ hit: DartHit) {
        guard let player = currentPlayer else { return }
        snapshot.players[snapshot.currentPlayerIndex].points += hit.points
        snapshot.visitPoints += hit.points
        snapshot.lastVisitTotal = snapshot.visitPoints
        finishVisitOrContinue(hit: hit, playerName: player.name)
        finishRoundGameIfNeeded()
    }

    private mutating func finishVisitOrContinue(hit: DartHit, playerName: String) {
        snapshot.lastVisitWasBust = false
        if snapshot.visitDarts.count == 3 {
            snapshot.phase = .visitComplete
            snapshot.statusMessage = visitFinishedMessage(for: currentPlayer)
        } else {
            snapshot.statusMessage = "\(playerName) hit \(hit.spokenLabel). \(aimHint())"
        }
    }

    private mutating func finishRoundGameIfNeeded() {
        guard snapshot.phase == .visitComplete,
              let regulation = snapshot.settings.kind.regulationRounds,
              snapshot.round >= regulation,
              snapshot.currentPlayerIndex == lastPlayerIndex else { return }

        let best = snapshot.players.map(\.points).max() ?? 0
        let leaders = snapshot.players.filter { $0.points == best }
        if leaders.count == 1, let winner = leaders.first {
            finishGame(for: winner.id)
        } else {
            snapshot.statusMessage = "Top score tied on \(best). Play another round on \(snapshot.settings.kind == .shanghai ? "20" : "the board")."
        }
    }

    private var lastPlayerIndex: Int {
        guard !snapshot.players.isEmpty else { return 0 }
        return (snapshot.startingPlayerIndex + snapshot.players.count - 1) % snapshot.players.count
    }

    private func aimHint() -> String {
        guard let player = currentPlayer else { return "" }
        switch snapshot.settings.kind {
        case .x01:
            return "Now \(player.remaining)"
        case .aroundTheClock:
            return "Aim at \(player.clockLabel)"
        case .cricket:
            return "Score \(player.points)"
        case .shanghai:
            return "Round \(snapshot.round): aim at \(shanghaiTarget). Score \(player.points)"
        case .countUp:
            return "Round \(snapshot.round): score \(player.points)"
        }
    }

    private func visitFinishedMessage(for player: Player?) -> String {
        guard let player else { return "Visit complete" }
        switch snapshot.settings.kind {
        case .x01:
            return "\(player.name) scored \(visitTotal), now \(player.remaining)"
        case .aroundTheClock:
            return "\(player.name) hit \(visitTotal) target\(visitTotal == 1 ? "" : "s"). Next aim: \(player.clockLabel)"
        case .cricket:
            return "\(player.name) scored \(visitTotal) this visit, total \(player.points)"
        case .shanghai, .countUp:
            return "\(player.name) scored \(visitTotal), total \(player.points)"
        }
    }

    private static func preparedPlayer(_ player: Player, settings: GameSettings, keepLegs: Bool = false) -> Player {
        var copy = player
        copy.remaining = settings.startingScore
        copy.clockTarget = 1
        copy.points = 0
        copy.cricketMarkCounts = [:]
        if !keepLegs {
            copy.legsWon = player.legsWon
        }
        return copy
    }

    private static func turnMessage(for player: Player, settings: GameSettings, round: Int) -> String {
        switch settings.kind {
        case .x01:
            return "\(player.name) to throw"
        case .aroundTheClock:
            return "\(player.name) to throw. Aim at \(player.clockLabel)"
        case .cricket:
            return "\(player.name) to throw. Close 20 to 15 and the bull"
        case .shanghai:
            return "\(player.name) to throw. Round \(round): aim at \(min(round, 20))"
        case .countUp:
            return "\(player.name) to throw. Round \(round) of \(max(round, 8))"
        }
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
        let wrapped = snapshot.currentPlayerIndex == snapshot.startingPlayerIndex
        snapshot.visitDarts = []
        snapshot.visitPoints = 0
        snapshot.lastVisitTotal = nil
        snapshot.lastVisitWasBust = false
        snapshot.phase = .throwing
        if wrapped, snapshot.settings.kind.regulationRounds != nil {
            snapshot.round += 1
        }
        if let player = currentPlayer {
            snapshot.visitStartRemaining = player.remaining
            snapshot.statusMessage = Self.turnMessage(for: player, settings: snapshot.settings, round: snapshot.round)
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
