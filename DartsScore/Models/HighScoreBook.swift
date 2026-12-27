import Foundation

struct HighScoreBook: Equatable, Codable {
    var bestThreeDartScores: [String: Int] = [:]

    func bestScore(for playerName: String) -> Int? {
        bestThreeDartScores[playerName]
    }

    /// Records a completed 3-dart visit. Returns true when an existing record is beaten.
    mutating func consider(playerName: String, visitTotal: Int) -> Bool {
        guard visitTotal > 0 else { return false }
        let previous = bestThreeDartScores[playerName]
        guard let previous else {
            bestThreeDartScores[playerName] = visitTotal
            return false
        }
        guard visitTotal > previous else { return false }
        bestThreeDartScores[playerName] = visitTotal
        return true
    }

    mutating func rename(from oldName: String, to newName: String) {
        guard oldName != newName, let score = bestThreeDartScores.removeValue(forKey: oldName) else { return }
        if let existing = bestThreeDartScores[newName] {
            bestThreeDartScores[newName] = max(existing, score)
        } else {
            bestThreeDartScores[newName] = score
        }
    }
}

struct RecordBreak: Equatable, Identifiable {
    var id: String { "\(playerName)-\(score)" }
    var playerName: String
    var score: Int
    var previousScore: Int
}
