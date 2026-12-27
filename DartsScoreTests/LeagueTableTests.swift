import XCTest
@testable import DartsScore

final class LeagueTableTests: XCTestCase {
    func testStandingsCountGamesWonAndMatchesWon() {
        var league = LeagueBook()
        league.record(
            MatchRecord(
                id: UUID(),
                date: Date(),
                bestOf: 3,
                doubleOut: true,
                startingScore: 501,
                winnerName: "Alice",
                scores: [
                    MatchGameScore(playerName: "Alice", gamesWon: 2),
                    MatchGameScore(playerName: "Bob", gamesWon: 1)
                ]
            )
        )
        league.record(
            MatchRecord(
                id: UUID(),
                date: Date(),
                bestOf: 5,
                doubleOut: false,
                startingScore: 501,
                winnerName: "Bob",
                scores: [
                    MatchGameScore(playerName: "Alice", gamesWon: 2),
                    MatchGameScore(playerName: "Bob", gamesWon: 3)
                ]
            )
        )

        let alice = league.standings.first { $0.playerName == "Alice" }
        let bob = league.standings.first { $0.playerName == "Bob" }

        XCTAssertEqual(alice?.gamesWon, 4)
        XCTAssertEqual(alice?.matchesWon, 1)
        XCTAssertEqual(alice?.matchesWonByBestOf[3], 1)
        XCTAssertEqual(bob?.gamesWon, 4)
        XCTAssertEqual(bob?.matchesWon, 1)
        XCTAssertEqual(bob?.matchesWonByBestOf[5], 1)
        XCTAssertEqual(league.standings.first?.playerName, "Alice")

        let withRoster = league.standings(including: ["Alice", "Bob", "Cara"])
        XCTAssertEqual(withRoster.first { $0.playerName == "Cara" }?.matchesPlayed, 0)
        XCTAssertEqual(withRoster.first { $0.playerName == "Alice" }?.gamesWon, 4)
    }

    func testRemovingAMatchUpdatesTheTable() {
        var league = LeagueBook()
        let id = UUID()
        league.record(
            MatchRecord(
                id: id,
                date: Date(),
                bestOf: 1,
                doubleOut: true,
                startingScore: 501,
                winnerName: "Alice",
                scores: [
                    MatchGameScore(playerName: "Alice", gamesWon: 1),
                    MatchGameScore(playerName: "Bob", gamesWon: 0)
                ]
            )
        )
        league.remove(id: id)
        XCTAssertTrue(league.standings.isEmpty)
        XCTAssertTrue(league.matches.isEmpty)
    }
}
