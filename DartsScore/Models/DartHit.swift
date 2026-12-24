import Foundation

enum DartMultiplier: Int, Codable, CaseIterable, Identifiable {
    case single = 1
    case double = 2
    case triple = 3

    var id: Int { rawValue }

    var prefix: String {
        switch self {
        case .single: return ""
        case .double: return "D"
        case .triple: return "T"
        }
    }

    var title: String {
        switch self {
        case .single: return "Single"
        case .double: return "Double"
        case .triple: return "Triple"
        }
    }
}

struct DartHit: Equatable, Codable, Identifiable {
    var id: UUID
    var segment: Int
    var multiplier: DartMultiplier
    var isMiss: Bool

    init(id: UUID = UUID(), segment: Int, multiplier: DartMultiplier, isMiss: Bool = false) {
        self.id = id
        self.segment = segment
        self.multiplier = multiplier
        self.isMiss = isMiss
    }

    static func miss() -> DartHit {
        DartHit(segment: 0, multiplier: .single, isMiss: true)
    }

    static func single(_ segment: Int) -> DartHit {
        DartHit(segment: segment, multiplier: .single)
    }

    static func double(_ segment: Int) -> DartHit {
        DartHit(segment: segment, multiplier: .double)
    }

    static func triple(_ segment: Int) -> DartHit {
        DartHit(segment: segment, multiplier: .triple)
    }

    static var outerBull: DartHit { DartHit(segment: 25, multiplier: .single) }
    static var innerBull: DartHit { DartHit(segment: 25, multiplier: .double) }

    var points: Int {
        if isMiss { return 0 }
        if segment == 25 {
            return multiplier == .double ? 50 : 25
        }
        return segment * multiplier.rawValue
    }

    var isDouble: Bool {
        !isMiss && multiplier == .double
    }

    var shortLabel: String {
        if isMiss { return "Miss" }
        if segment == 25 {
            return multiplier == .double ? "Bull" : "25"
        }
        return "\(multiplier.prefix)\(segment)"
    }

    var spokenLabel: String {
        if isMiss { return "Miss" }
        if segment == 25 {
            return multiplier == .double ? "Bullseye 50" : "Outer bull 25"
        }
        switch multiplier {
        case .single: return "Single \(segment)"
        case .double: return "Double \(segment)"
        case .triple: return "Triple \(segment)"
        }
    }

    static func == (lhs: DartHit, rhs: DartHit) -> Bool {
        lhs.segment == rhs.segment && lhs.multiplier == rhs.multiplier && lhs.isMiss == rhs.isMiss
    }
}
