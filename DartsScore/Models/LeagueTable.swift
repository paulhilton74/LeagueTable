import Foundation

struct MatchGameScore: Equatable, Codable, Identifiable {
    var id: String { playerName }
    var playerName: String
    var gamesWon: Int
}

struct MatchRecord: Identifiable, Equatable, Codable {
    var id: UUID
    var date: Date
    var bestOf: Int
    var doubleOut: Bool
    var startingScore: Int
    var winnerName: String
    var scores: [MatchGameScore]
    var gameKind: GameKind

    init(
        id: UUID,
        date: Date,
        bestOf: Int,
        doubleOut: Bool,
        startingScore: Int,
        winnerName: String,
        scores: [MatchGameScore],
        gameKind: GameKind = .x01
    ) {
        self.id = id
        self.date = date
        self.bestOf = bestOf
        self.doubleOut = doubleOut
        self.startingScore = startingScore
        self.winnerName = winnerName
        self.scores = scores
        self.gameKind = gameKind
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        date = try container.decode(Date.self, forKey: .date)
        bestOf = try container.decode(Int.self, forKey: .bestOf)
        doubleOut = try container.decode(Bool.self, forKey: .doubleOut)
        startingScore = try container.decode(Int.self, forKey: .startingScore)
        winnerName = try container.decode(String.self, forKey: .winnerName)
        scores = try container.decode([MatchGameScore].self, forKey: .scores)
        gameKind = try container.decodeIfPresent(GameKind.self, forKey: .gameKind) ?? .x01
    }
}

struct LeagueStanding: Identifiable, Equatable {
    var id: String { playerName }
    var playerName: String
    var gamesWon: Int
    var gamesPlayed: Int
    var matchesWon: Int
    var matchesPlayed: Int
    var matchesWonByBestOf: [Int: Int]
}

struct LeagueBook: Equatable, Codable {
    var matches: [MatchRecord] = []

    func standings(including rosterNames: [String] = []) -> [LeagueStanding] {
        var table: [String: LeagueStanding] = [:]
        for name in rosterNames {
            table[name] = LeagueStanding(
                playerName: name,
                gamesWon: 0,
                gamesPlayed: 0,
                matchesWon: 0,
                matchesPlayed: 0,
                matchesWonByBestOf: [:]
            )
        }

        for match in matches {
            let gamesInMatch = match.scores.reduce(0) { $0 + $1.gamesWon }
            for score in match.scores {
                var row = table[score.playerName] ?? LeagueStanding(
                    playerName: score.playerName,
                    gamesWon: 0,
                    gamesPlayed: 0,
                    matchesWon: 0,
                    matchesPlayed: 0,
                    matchesWonByBestOf: [:]
                )
                row.gamesWon += score.gamesWon
                row.gamesPlayed += gamesInMatch
                row.matchesPlayed += 1
                if score.playerName == match.winnerName {
                    row.matchesWon += 1
                    row.matchesWonByBestOf[match.bestOf, default: 0] += 1
                }
                table[score.playerName] = row
            }
        }

        return table.values.sorted {
            if $0.matchesWon != $1.matchesWon { return $0.matchesWon > $1.matchesWon }
            if $0.gamesWon != $1.gamesWon { return $0.gamesWon > $1.gamesWon }
            return $0.playerName.localizedCaseInsensitiveCompare($1.playerName) == .orderedAscending
        }
    }

    var standings: [LeagueStanding] {
        standings()
    }

    mutating func record(_ match: MatchRecord) {
        matches.removeAll { $0.id == match.id }
        matches.insert(match, at: 0)
    }

    mutating func remove(id: UUID) {
        matches.removeAll { $0.id == id }
    }
}
