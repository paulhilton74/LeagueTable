import Foundation

struct Player: Identifiable, Equatable, Codable {
    var id: UUID
    var name: String
    var remaining: Int
    var legsWon: Int
    var clockTarget: Int
    var points: Int
    var cricketMarkCounts: [String: Int]

    init(
        id: UUID = UUID(),
        name: String,
        remaining: Int,
        legsWon: Int = 0,
        clockTarget: Int = 1,
        points: Int = 0,
        cricketMarkCounts: [String: Int] = [:]
    ) {
        self.id = id
        self.name = name
        self.remaining = remaining
        self.legsWon = legsWon
        self.clockTarget = clockTarget
        self.points = points
        self.cricketMarkCounts = cricketMarkCounts
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        remaining = try container.decode(Int.self, forKey: .remaining)
        legsWon = try container.decodeIfPresent(Int.self, forKey: .legsWon) ?? 0
        clockTarget = try container.decodeIfPresent(Int.self, forKey: .clockTarget) ?? 1
        points = try container.decodeIfPresent(Int.self, forKey: .points) ?? 0
        cricketMarkCounts = try container.decodeIfPresent([String: Int].self, forKey: .cricketMarkCounts) ?? [:]
    }

    func cricketMarks(for number: Int) -> Int {
        cricketMarkCounts[String(number)] ?? 0
    }

    var hasClosedCricket: Bool {
        CricketBoard.numbers.allSatisfy { cricketMarks(for: $0) >= 3 }
    }

    var clockLabel: String {
        clockTarget >= 25 ? "Bull" : "\(clockTarget)"
    }
}

enum CricketBoard {
    static let numbers = [20, 19, 18, 17, 16, 15, 25]

    static func value(for number: Int) -> Int {
        number == 25 ? 25 : number
    }

    static func marks(for hit: DartHit) -> (number: Int, marks: Int)? {
        guard !hit.isMiss else { return nil }
        if hit.segment == 25 {
            return (25, hit.multiplier == .double ? 2 : 1)
        }
        guard numbers.contains(hit.segment) else { return nil }
        return (hit.segment, hit.multiplier.rawValue)
    }
}
