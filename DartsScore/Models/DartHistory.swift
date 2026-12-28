import Foundation

/// One dart that was scored for a player, kept so the heatmap can show every dart since the player joined.
struct ThrownDart: Equatable, Codable {
    var playerName: String
    var kind: GameKind
    var segment: Int
    var multiplier: DartMultiplier
    var isMiss: Bool
}

struct DartHistory: Equatable, Codable {
    var darts: [ThrownDart] = []

    mutating func record(playerName: String, kind: GameKind, hit: DartHit) {
        darts.append(ThrownDart(
            playerName: playerName,
            kind: kind,
            segment: hit.segment,
            multiplier: hit.multiplier,
            isMiss: hit.isMiss
        ))
    }

    mutating func rename(from oldName: String, to newName: String) {
        guard oldName != newName else { return }
        for index in darts.indices where darts[index].playerName == oldName {
            darts[index].playerName = newName
        }
    }

    /// Every name with recorded darts, plus the roster, without duplicates.
    func playerNames(including roster: [String]) -> [String] {
        var names = roster
        for dart in darts where !names.contains(dart.playerName) {
            names.append(dart.playerName)
        }
        return names
    }
}

/// How many times one bed was hit.
struct BedKey: Hashable {
    var segment: Int
    var multiplier: DartMultiplier

    var label: String {
        DartHit(segment: segment, multiplier: multiplier).spokenLabel
    }
}

struct DartHeatmap: Equatable {
    var counts: [BedKey: Int] = [:]
    var misses = 0

    var totalDarts: Int { counts.values.reduce(0, +) + misses }
    var landedDarts: Int { counts.values.reduce(0, +) }
    var highestCount: Int { counts.values.max() ?? 0 }

    static func make(from darts: [ThrownDart], playerName: String, kind: GameKind?) -> DartHeatmap {
        var map = DartHeatmap()
        for dart in darts where dart.playerName == playerName && (kind == nil || dart.kind == kind) {
            if dart.isMiss {
                map.misses += 1
            } else {
                map.counts[BedKey(segment: dart.segment, multiplier: dart.multiplier), default: 0] += 1
            }
        }
        return map
    }

    func count(segment: Int, multiplier: DartMultiplier) -> Int {
        counts[BedKey(segment: segment, multiplier: multiplier)] ?? 0
    }

    /// The beds hit most often, most first.
    var mostHit: [(bed: BedKey, count: Int)] {
        counts
            .sorted { lhs, rhs in
                lhs.value != rhs.value ? lhs.value > rhs.value : lhs.key.label < rhs.key.label
            }
            .map { (bed: $0.key, count: $0.value) }
    }
}
