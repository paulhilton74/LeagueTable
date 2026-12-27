import Foundation

struct Player: Identifiable, Equatable, Codable {
    var id: UUID
    var name: String
    var remaining: Int
    var legsWon: Int

    init(id: UUID = UUID(), name: String, remaining: Int, legsWon: Int = 0) {
        self.id = id
        self.name = name
        self.remaining = remaining
        self.legsWon = legsWon
    }
}
