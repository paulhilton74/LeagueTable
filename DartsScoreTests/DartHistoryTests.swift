import XCTest
@testable import DartsScore

final class DartHistoryTests: XCTestCase {
    func testHeatmapCountsEachBedSeparately() {
        var history = DartHistory()
        for _ in 0..<17 { history.record(playerName: "Cara", kind: .x01, hit: .single(20)) }
        for _ in 0..<3 { history.record(playerName: "Cara", kind: .x01, hit: .double(20)) }
        history.record(playerName: "Cara", kind: .x01, hit: .triple(20))
        history.record(playerName: "Cara", kind: .x01, hit: .miss())
        history.record(playerName: "Ben", kind: .x01, hit: .single(20))

        let map = DartHeatmap.make(from: history.darts, playerName: "Cara", kind: nil)
        XCTAssertEqual(map.count(segment: 20, multiplier: .single), 17)
        XCTAssertEqual(map.count(segment: 20, multiplier: .double), 3)
        XCTAssertEqual(map.count(segment: 20, multiplier: .triple), 1)
        XCTAssertEqual(map.misses, 1)
        XCTAssertEqual(map.totalDarts, 22)
        XCTAssertEqual(map.mostHit.first?.count, 17)
    }

    func testHeatmapFiltersByGame() {
        var history = DartHistory()
        history.record(playerName: "Cara", kind: .x01, hit: .single(5))
        history.record(playerName: "Cara", kind: .cricket, hit: .single(5))
        history.record(playerName: "Cara", kind: .cricket, hit: .innerBull)

        XCTAssertEqual(DartHeatmap.make(from: history.darts, playerName: "Cara", kind: .cricket).totalDarts, 2)
        XCTAssertEqual(DartHeatmap.make(from: history.darts, playerName: "Cara", kind: nil).totalDarts, 3)
        XCTAssertEqual(DartHeatmap.make(from: history.darts, playerName: "Cara", kind: .cricket).count(segment: 25, multiplier: .double), 1)
    }

    func testRenamingAPlayerMovesTheirDarts() {
        var history = DartHistory()
        history.record(playerName: "Cara", kind: .x01, hit: .single(1))
        history.rename(from: "Cara", to: "Cara B")
        XCTAssertEqual(DartHeatmap.make(from: history.darts, playerName: "Cara B", kind: nil).totalDarts, 1)
        XCTAssertEqual(history.playerNames(including: ["Player 1"]), ["Player 1", "Cara B"])
    }
}
