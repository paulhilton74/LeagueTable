import XCTest
@testable import DartsScore

final class GameEngineTests: XCTestCase {
    func testVisitIsAddedThenSubtractedFromRemaining() {
        var game = makeGame()
        XCTAssertEqual(game.recordDart(.triple(20)), .recorded)
        XCTAssertEqual(game.recordDart(.triple(20)), .recorded)
        XCTAssertEqual(game.recordDart(.single(20)), .recorded)

        XCTAssertEqual(game.visitTotal, 140)
        XCTAssertEqual(game.currentPlayer?.remaining, 361)
        XCTAssertEqual(game.phase, .visitComplete)
        XCTAssertEqual(game.snapshot.lastVisitTotal, 140)
    }

    func testBustRestoresScoreFromStartOfVisit() {
        var game = makeGame(startingScore: 40, doubleOut: true)
        XCTAssertEqual(game.recordDart(.triple(20)), .bust)
        XCTAssertEqual(game.currentPlayer?.remaining, 40)
        XCTAssertTrue(game.snapshot.lastVisitWasBust)
        XCTAssertEqual(game.phase, .visitComplete)
    }

    func testLeavingOneIsABustWhenDoubleOutIsOn() {
        var game = makeGame(startingScore: 21, doubleOut: true)
        XCTAssertEqual(game.recordDart(.single(20)), .bust)
        XCTAssertEqual(game.currentPlayer?.remaining, 21)
    }

    func testCheckoutMustFinishOnADouble() {
        var game = makeGame(startingScore: 40, doubleOut: true)
        XCTAssertEqual(game.recordDart(.single(20)), .recorded)
        XCTAssertEqual(game.recordDart(.single(20)), .bust)
        XCTAssertEqual(game.currentPlayer?.remaining, 40)
    }

    func testDoubleCheckoutWinsTheLeg() {
        var game = makeGame(startingScore: 40, doubleOut: true)
        XCTAssertEqual(game.recordDart(.double(20)), .checkout)
        XCTAssertEqual(game.currentPlayer?.remaining, 0)
        XCTAssertEqual(game.currentPlayer?.legsWon, 1)
        if case .matchWon = game.phase {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected the match to be won")
        }
    }

    func testBestOfThreeNeedsTwoGames() {
        var game = makeGame(startingScore: 40, doubleOut: true, bestOf: 3)
        XCTAssertEqual(game.recordDart(.double(20)), .checkout)
        if case .legWon = game.phase {
            XCTAssertEqual(game.currentPlayer?.legsWon, 1)
        } else {
            XCTFail("Expected the first game to end without winning the match")
        }

        game.startNextLeg()
        XCTAssertEqual(game.currentPlayer?.name, "Bob")
        _ = game.recordDart(.miss())
        _ = game.recordDart(.miss())
        _ = game.recordDart(.miss())
        game.confirmNextPlayer()
        XCTAssertEqual(game.currentPlayer?.name, "Alice")
        XCTAssertEqual(game.recordDart(.double(20)), .checkout)
        XCTAssertEqual(game.players[0].legsWon, 2)
        if case .matchWon = game.phase {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected the best-of-three match to be won")
        }
    }

    func testStraightOutAllowsASingleToWin() {
        var game = makeGame(startingScore: 20, doubleOut: false)
        XCTAssertEqual(game.recordDart(.single(20)), .checkout)
        XCTAssertEqual(game.currentPlayer?.remaining, 0)
    }

    func testBullCountsAsADoubleForCheckout() {
        var game = makeGame(startingScore: 50, doubleOut: true)
        XCTAssertEqual(game.recordDart(.innerBull), .checkout)
        XCTAssertEqual(game.currentPlayer?.remaining, 0)
    }

    func testNextPlayerStartsAfterVisit() {
        var game = makeGame()
        _ = game.recordDart(.single(20))
        _ = game.recordDart(.single(20))
        _ = game.recordDart(.single(20))
        game.confirmNextPlayer()

        XCTAssertEqual(game.currentPlayer?.name, "Bob")
        XCTAssertEqual(game.players[0].remaining, 441)
        XCTAssertTrue(game.visitDarts.isEmpty)
        XCTAssertEqual(game.phase, .throwing)
    }

    func testManualVisitSubtractsFromTotal() {
        var game = makeGame()
        XCTAssertEqual(game.recordManualVisit(total: 85, finishedOnDouble: false), .recorded)
        XCTAssertEqual(game.currentPlayer?.remaining, 416)
        XCTAssertEqual(game.phase, .visitComplete)
    }

    func testManualCheckoutRequiresDoubleConfirmation() {
        var game = makeGame(startingScore: 32, doubleOut: true)
        XCTAssertEqual(game.recordManualVisit(total: 32, finishedOnDouble: false), .bust)
        XCTAssertEqual(game.currentPlayer?.remaining, 32)

        game.undo()
        XCTAssertEqual(game.recordManualVisit(total: 32, finishedOnDouble: true), .checkout)
        XCTAssertEqual(game.currentPlayer?.remaining, 0)
    }

    func testAdjustRemainingScore() {
        var game = makeGame()
        let id = game.players[0].id
        game.adjustRemaining(for: id, to: 170)
        XCTAssertEqual(game.players[0].remaining, 170)
    }

    func testResetMatchRestoresStartingScores() {
        var game = makeGame()
        _ = game.recordDart(.triple(20))
        game.resetMatch()
        XCTAssertEqual(game.players[0].remaining, 501)
        XCTAssertEqual(game.players[1].remaining, 501)
        XCTAssertTrue(game.visitDarts.isEmpty)
        XCTAssertEqual(game.currentPlayer?.name, "Alice")
    }

    func testAdjustClockTargetAndPoints() {
        var clock = GameEngine(
            players: [Player(name: "Alice", remaining: 0), Player(name: "Bob", remaining: 0)],
            settings: GameSettings(kind: .aroundTheClock, startingScore: 0, doubleOut: false, bestOf: 1)
        )
        clock.adjustClockTarget(for: clock.players[1].id, to: 12)
        XCTAssertEqual(clock.players[1].clockTarget, 12)

        var countUp = GameEngine(
            players: [Player(name: "Alice", remaining: 0), Player(name: "Bob", remaining: 0)],
            settings: GameSettings(kind: .countUp, startingScore: 0, doubleOut: false, bestOf: 1)
        )
        countUp.adjustPoints(for: countUp.players[0].id, to: 45)
        XCTAssertEqual(countUp.players[0].points, 45)
    }

    func testAddAndRemovePlayers() {
        var game = makeGame()
        game.addPlayer(name: "Cara")
        XCTAssertEqual(game.players.map(\.name), ["Alice", "Bob", "Cara"])

        game.removePlayer(id: game.players[1].id)
        XCTAssertEqual(game.players.map(\.name), ["Alice", "Cara"])
        XCTAssertEqual(game.currentPlayer?.name, "Alice")
    }

    func testCannotRemoveTheLastPlayer() {
        var game = GameEngine(players: [Player(name: "Solo", remaining: 501)])
        game.removePlayer(id: game.players[0].id)
        XCTAssertEqual(game.players.count, 1)
    }

    func testBustRemovesTheVisitDartsAndMovesToTheNextPlayer() {
        var game = makeGame()
        _ = game.recordDart(.triple(20))
        _ = game.recordDart(.single(20))
        XCTAssertEqual(game.currentPlayer?.remaining, 421)

        game.bustAndAdvance()
        XCTAssertEqual(game.players[0].remaining, 501)
        XCTAssertEqual(game.currentPlayer?.name, "Bob")
        XCTAssertEqual(game.phase, .throwing)
        XCTAssertTrue(game.visitDarts.isEmpty)

        game.undo()
        XCTAssertEqual(game.currentPlayer?.name, "Alice")
        XCTAssertEqual(game.currentPlayer?.remaining, 421)
        XCTAssertEqual(game.visitDarts, [.triple(20), .single(20)])
    }

    func testBustOnlyAppliesToCountdownGames() {
        var game = GameEngine(
            players: [Player(name: "Alice", remaining: 501), Player(name: "Bob", remaining: 501)],
            settings: GameSettings(kind: .countUp, startingScore: 501, doubleOut: true)
        )
        _ = game.recordDart(.single(20))
        game.bustAndAdvance()
        XCTAssertEqual(game.currentPlayer?.name, "Alice")
        XCTAssertEqual(game.currentPlayer?.points, 20)
    }

    func testEndingATurnWithNoDartsCanBeUndone() {
        var game = makeGame()
        game.endVisitEarly()
        XCTAssertEqual(game.currentPlayer?.name, "Bob")
        game.undo()
        XCTAssertEqual(game.currentPlayer?.name, "Alice")
    }

    func testSoloPracticeVisitReturnsToTheSamePlayer() throws {
        let settings = GameSettings(startingScore: 501, doubleOut: true, bestOf: 1, practice: true)
        let decoded = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertTrue(decoded.practice)

        var game = GameEngine(
            players: [Player(name: "Cara", remaining: 501)],
            settings: settings
        )
        XCTAssertEqual(game.recordDart(.single(20)), .recorded)
        XCTAssertEqual(game.recordDart(.single(20)), .recorded)
        XCTAssertEqual(game.recordDart(.single(20)), .recorded)
        XCTAssertEqual(game.phase, .visitComplete)
        XCTAssertEqual(game.currentPlayer?.remaining, 441)

        game.confirmNextPlayer()
        XCTAssertEqual(game.phase, .throwing)
        XCTAssertEqual(game.currentPlayer?.name, "Cara")
        XCTAssertEqual(game.currentPlayer?.remaining, 441)
    }

    func testUndoRestoresPreviousDart() {
        var game = makeGame()
        _ = game.recordDart(.triple(20))
        XCTAssertEqual(game.currentPlayer?.remaining, 441)
        game.undo()
        XCTAssertEqual(game.currentPlayer?.remaining, 501)
        XCTAssertTrue(game.visitDarts.isEmpty)
    }

    func testThreeDartCheckoutPath() {
        var game = makeGame(startingScore: 100, doubleOut: true)
        XCTAssertEqual(game.recordDart(.triple(20)), .recorded)
        XCTAssertEqual(game.currentPlayer?.remaining, 40)
        XCTAssertEqual(game.recordDart(.double(20)), .checkout)
    }

    private func makeGame(startingScore: Int = 501, doubleOut: Bool = true, bestOf: Int = 1) -> GameEngine {
        GameEngine(
            players: [
                Player(name: "Alice", remaining: startingScore),
                Player(name: "Bob", remaining: startingScore)
            ],
            settings: GameSettings(startingScore: startingScore, doubleOut: doubleOut, bestOf: bestOf)
        )
    }
}
