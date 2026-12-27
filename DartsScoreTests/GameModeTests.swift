import XCTest
@testable import DartsScore

final class GameModeTests: XCTestCase {
    func testAroundTheClockAdvancesOnlyOnTheCurrentNumber() {
        var game = makeGame(.aroundTheClock)
        XCTAssertEqual(game.currentPlayer?.clockTarget, 1)

        XCTAssertEqual(game.recordDart(.single(20)), .recorded)
        XCTAssertEqual(game.currentPlayer?.clockTarget, 1)

        XCTAssertEqual(game.recordDart(.triple(1)), .recorded)
        XCTAssertEqual(game.currentPlayer?.clockTarget, 2)

        XCTAssertEqual(game.recordDart(.double(2)), .recorded)
        XCTAssertEqual(game.currentPlayer?.clockTarget, 3)
        XCTAssertEqual(game.phase, .visitComplete)
    }

    func testAroundTheClockWinsOnTheBullAfterTwenty() {
        var game = makeGame(.aroundTheClock)
        game.setClockTargetForTesting(20)
        XCTAssertEqual(game.recordDart(.single(20)), .recorded)
        XCTAssertEqual(game.currentPlayer?.clockTarget, 25)
        XCTAssertEqual(game.recordDart(.outerBull), .checkout)
        XCTAssertEqual(game.currentPlayer?.legsWon, 1)
    }

    func testCricketClosesANumberThenScoresWhileAnOpponentIsOpen() {
        var game = makeGame(.cricket)
        XCTAssertEqual(game.recordDart(.triple(20)), .recorded)
        XCTAssertEqual(game.players[0].cricketMarks(for: 20), 3)
        XCTAssertEqual(game.players[0].points, 0)

        XCTAssertEqual(game.recordDart(.single(20)), .recorded)
        XCTAssertEqual(game.players[0].points, 20)

        XCTAssertEqual(game.recordDart(.miss()), .recorded)
        XCTAssertEqual(game.phase, .visitComplete)
    }

    func testCricketWinRequiresClosingEveryNumberAndLeadingOnPoints() {
        var game = makeGame(.cricket)

        // Bob closes 20 and scores 20 while Alice is still open.
        _ = game.recordDart(.miss())
        _ = game.recordDart(.miss())
        _ = game.recordDart(.miss())
        game.confirmNextPlayer()
        XCTAssertEqual(game.recordDart(.triple(20)), .recorded)
        XCTAssertEqual(game.recordDart(.single(20)), .recorded)
        XCTAssertEqual(game.players[1].points, 20)
        _ = game.recordDart(.miss())
        game.confirmNextPlayer()

        closeCricket(for: &game, playerIndex: 0)
        if game.phase == .visitComplete {
            game.confirmNextPlayer()
            _ = game.recordDart(.miss())
            _ = game.recordDart(.miss())
            _ = game.recordDart(.miss())
            game.confirmNextPlayer()
        }
        XCTAssertEqual(game.currentPlayer?.name, "Alice")
        XCTAssertEqual(game.phase, .throwing)
        XCTAssertEqual(game.players[0].points, 0)
        XCTAssertLessThan(game.players[0].points, game.players[1].points)

        XCTAssertEqual(game.recordDart(.double(19)), .checkout)
        XCTAssertEqual(game.players[0].points, 38)
        if case .matchWon = game.phase {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected cricket to be won once every number is closed and the score leads")
        }
    }

    func testShanghaiScoresOnlyTheRoundNumberAndCanWinWithAShanghai() {
        var game = makeGame(.shanghai)
        XCTAssertEqual(game.snapshot.round, 1)
        XCTAssertEqual(game.recordDart(.single(5)), .recorded)
        XCTAssertEqual(game.players[0].points, 0)

        game.undo()
        XCTAssertEqual(game.recordDart(.single(1)), .recorded)
        XCTAssertEqual(game.recordDart(.double(1)), .recorded)
        XCTAssertEqual(game.recordDart(.triple(1)), .checkout)
        if case .matchWon = game.phase {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected a Shanghai to win the game")
        }
    }

    func testCountUpAddsEveryDartAndTheHigherScoreWinsAfterEightRounds() {
        var game = makeGame(.countUp)
        XCTAssertEqual(game.recordDart(.triple(20)), .recorded)
        XCTAssertEqual(game.recordDart(.triple(20)), .recorded)
        XCTAssertEqual(game.recordDart(.single(20)), .recorded)
        XCTAssertEqual(game.players[0].points, 140)
        XCTAssertEqual(game.phase, .visitComplete)

        finishRegulationRounds(game: &game, aliceVisit: 60, bobVisit: 45)
        if case .matchWon = game.phase {
            XCTAssertEqual(game.players[0].name, "Alice")
        } else {
            XCTFail("Expected Count Up to end after 8 rounds")
        }
        XCTAssertGreaterThan(game.players[0].points, game.players[1].points)
    }

    func testManualVisitIsIgnoredOutside501() {
        var game = makeGame(.aroundTheClock)
        XCTAssertEqual(game.recordManualVisit(total: 60, finishedOnDouble: false), .ignored)
        XCTAssertEqual(game.currentPlayer?.clockTarget, 1)
    }

    private func makeGame(_ kind: GameKind) -> GameEngine {
        GameEngine(
            players: [
                Player(name: "Alice", remaining: 501),
                Player(name: "Bob", remaining: 501)
            ],
            settings: GameSettings(kind: kind, startingScore: 501, doubleOut: true, bestOf: 1)
        )
    }

    private func closeCricket(for game: inout GameEngine, playerIndex: Int) {
        XCTAssertEqual(game.currentPlayerIndex, playerIndex)
        for number in [20, 19, 18] {
            _ = game.recordDart(.triple(number))
        }
        game.confirmNextPlayerIfNeeded()
        if game.currentPlayerIndex != playerIndex {
            // The other player throws a blank visit so the closer can continue.
            _ = game.recordDart(.miss())
            _ = game.recordDart(.miss())
            _ = game.recordDart(.miss())
            game.confirmNextPlayer()
        }
        for number in [17, 16, 15] {
            _ = game.recordDart(.triple(number))
        }
        game.confirmNextPlayerIfNeeded()
        if game.currentPlayerIndex != playerIndex {
            _ = game.recordDart(.miss())
            _ = game.recordDart(.miss())
            _ = game.recordDart(.miss())
            game.confirmNextPlayer()
        }
        _ = game.recordDart(.single(25))
        _ = game.recordDart(.double(25))
        _ = game.recordDart(.miss())
        XCTAssertTrue(game.players[playerIndex].hasClosedCricket)
    }

    private func finishRegulationRounds(game: inout GameEngine, aliceVisit: Int, bobVisit: Int) {
        // Round 1 Alice already scored 140. Finish Bob's first visit, then play rounds 2...8.
        game.confirmNextPlayer()
        applyVisit(&game, totalHint: bobVisit)
        for _ in 2...8 {
            applyVisit(&game, totalHint: aliceVisit)
            if case .matchWon = game.phase { return }
            if case .legWon = game.phase { return }
            applyVisit(&game, totalHint: bobVisit)
        }
    }

    private func applyVisit(_ game: inout GameEngine, totalHint: Int) {
        if case .throwing = game.phase {
            // Count Up scores the darts that land. Use three singles that add to the hint when possible.
            let first = min(20, totalHint)
            let second = min(20, max(0, totalHint - first))
            let third = min(20, max(0, totalHint - first - second))
            _ = game.recordDart(first == 0 ? .miss() : .single(first))
            _ = game.recordDart(second == 0 ? .miss() : .single(second))
            _ = game.recordDart(third == 0 ? .miss() : .single(third))
        }
        if game.phase == .visitComplete {
            game.confirmNextPlayer()
        }
    }
}

private extension GameEngine {
    mutating func confirmNextPlayerIfNeeded() {
        if phase == .visitComplete {
            confirmNextPlayer()
        }
    }

    mutating func setClockTargetForTesting(_ target: Int) {
        replaceClockTarget(target)
    }
}
