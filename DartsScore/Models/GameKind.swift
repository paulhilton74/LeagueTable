import Foundation

enum GameKind: String, Codable, CaseIterable, Identifiable {
    case x01
    case aroundTheClock
    case cricket
    case shanghai
    case countUp

    var id: String { rawValue }

    var title: String {
        switch self {
        case .x01: return "501"
        case .aroundTheClock: return "Around the Clock"
        case .cricket: return "Cricket"
        case .shanghai: return "Shanghai"
        case .countUp: return "Count Up"
        }
    }

    var summary: String {
        switch self {
        case .x01:
            return "Count down from 501, 301, or 701 to exactly zero."
        case .aroundTheClock:
            return "Hit 1 through 20 in order, then finish on the bull."
        case .cricket:
            return "Close 20 to 15 and the bull, then score more points than everyone else."
        case .shanghai:
            return "Score on each round's number from 1 to 20. A Shanghai wins at once."
        case .countUp:
            return "Throw 8 rounds and finish with the highest total."
        }
    }

    var instructions: [String] {
        switch self {
        case .x01:
            return [
                "Each player starts on the chosen score: 301, 501, or 701.",
                "Throw up to 3 darts. The visit total is added up, then taken off your score.",
                "If the visit would take you below zero, or leave 1 when double to win is on, it is a bust. Your score stays where it was.",
                "Reach exactly zero to win the game. With double to win, the last dart must be a double, including the bullseye.",
                "The first player to win the chosen number of games wins the match."
            ]
        case .aroundTheClock:
            return [
                "Start by aiming at 1. The scoreboard shows the number you need.",
                "Any single, double, or triple of that number counts, and you then move on to the next number.",
                "A dart that misses your current number does nothing. Stay on the same number until you hit it.",
                "After you hit 20, aim at the bull. The outer bull or the bullseye finishes the game.",
                "The first player to hit the bull after 20 wins the game."
            ]
        case .cricket:
            return [
                "Only 20, 19, 18, 17, 16, 15, and the bull count.",
                "You need 3 marks to close a number. A single is 1 mark, a double is 2, and a triple is 3.",
                "On the bull, the outer ring is 1 mark and the bullseye is 2 marks.",
                "After you have closed a number, extra hits score that number's points if any opponent has not closed it yet.",
                "To win, close every number and have at least as many points as every other player. If you are closed out but behind, keep scoring until you catch the lead."
            ]
        case .shanghai:
            return [
                "There are 20 rounds. In round 1 everyone aims at 1, then 2, and so on up to 20.",
                "Only darts in that round's number score. A single scores the number, a double scores twice the number, and a triple scores three times the number.",
                "Any other dart scores nothing.",
                "If one visit hits the single, the double, and the triple of the round number, that is a Shanghai and you win immediately.",
                "After round 20, the highest score wins. If the top score is tied, play another round on 20. The highest total then wins."
            ]
        case .countUp:
            return [
                "Each player throws 3 darts in every round, for 8 rounds.",
                "Every dart scores what it hits. A miss scores nothing. The most you can score in one visit is 180.",
                "Your total is the sum of every dart you have thrown.",
                "After 8 rounds, the highest total wins the game.",
                "If the top score is tied, play another round. The highest total after that round wins."
            ]
        }
    }

    var usesCountdown: Bool { self == .x01 }

    var tracksThreeDartRecord: Bool {
        self == .x01 || self == .countUp
    }

    var regulationRounds: Int? {
        switch self {
        case .shanghai: return 20
        case .countUp: return 8
        case .x01, .aroundTheClock, .cricket: return nil
        }
    }
}
