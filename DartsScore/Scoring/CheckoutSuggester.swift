import Foundation

enum CheckoutSuggester {
    static func suggestion(remaining: Int, dartsLeft: Int, doubleOut: Bool) -> String? {
        guard remaining > 1, remaining <= 170, dartsLeft > 0 else { return nil }
        if remaining == 50, doubleOut { return "Bull" }
        if !doubleOut, remaining <= 60 {
            if remaining <= 20 { return "\(remaining)" }
            if remaining == 25 { return "25" }
            if remaining <= 40, remaining.isMultiple(of: 2) { return "D\(remaining / 2)" }
        }
        if doubleOut, remaining <= 40, remaining.isMultiple(of: 2) {
            return "D\(remaining / 2)"
        }
        return twoDartOrThreeDart(remaining: remaining, dartsLeft: dartsLeft, doubleOut: doubleOut)
    }

    private static func twoDartOrThreeDart(remaining: Int, dartsLeft: Int, doubleOut: Bool) -> String? {
        if dartsLeft >= 2, let path = finishingPath(remaining: remaining, darts: 2, doubleOut: doubleOut) {
            return path
        }
        if dartsLeft >= 3, let path = finishingPath(remaining: remaining, darts: 3, doubleOut: doubleOut) {
            return path
        }
        return nil
    }

    private static func finishingPath(remaining: Int, darts: Int, doubleOut: Bool) -> String? {
        let finishes = scoringDarts()
        if darts == 2 {
            for first in finishes {
                let left = remaining - first.points
                if left <= 0 { continue }
                if let last = checkoutDart(for: left, doubleOut: doubleOut) {
                    return "\(first.shortLabel) \(last.shortLabel)"
                }
            }
        }
        if darts == 3 {
            let preferredFirst = [DartHit.triple(20), .triple(19), .triple(18), .triple(17)]
            for first in preferredFirst + finishes {
                let afterFirst = remaining - first.points
                if afterFirst <= 1 { continue }
                for second in finishes {
                    let left = afterFirst - second.points
                    if left <= 0 { continue }
                    if let last = checkoutDart(for: left, doubleOut: doubleOut) {
                        return "\(first.shortLabel) \(second.shortLabel) \(last.shortLabel)"
                    }
                }
            }
        }
        return nil
    }

    private static func checkoutDart(for remaining: Int, doubleOut: Bool) -> DartHit? {
        if remaining == 50 { return doubleOut ? .innerBull : .innerBull }
        if doubleOut {
            if remaining == 25 { return nil }
            if remaining <= 40, remaining.isMultiple(of: 2) {
                return .double(remaining / 2)
            }
            return nil
        }
        if remaining <= 20 { return .single(remaining) }
        if remaining == 25 { return .outerBull }
        if remaining <= 40, remaining.isMultiple(of: 2) { return .double(remaining / 2) }
        if remaining <= 60, remaining.isMultiple(of: 3) { return .triple(remaining / 3) }
        return nil
    }

    private static func scoringDarts() -> [DartHit] {
        var darts: [DartHit] = [.triple(20), .triple(19), .triple(18), .innerBull, .outerBull]
        for segment in [20, 19, 18, 17, 16, 15, 14, 12, 10, 8] {
            darts.append(.triple(segment))
            darts.append(.double(segment))
            darts.append(.single(segment))
        }
        return darts
    }
}
