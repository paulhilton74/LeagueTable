import SwiftUI

struct ScoreboardView: View {
    @EnvironmentObject private var store: GameStore

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(store.players.enumerated()), id: \.element.id) { index, player in
                    playerCard(player, isCurrent: index == store.currentPlayerIndex)
                }
            }
            .padding(.vertical, 2)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("scoreboard")
    }

    private func playerCard(_ player: Player, isCurrent: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(player.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isCurrent ? Color.black.opacity(0.7) : Theme.cream.opacity(0.8))
                .lineLimit(1)
            Text(primaryScore(for: player))
                .font(.system(size: 28, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(isCurrent ? Color.black : Theme.cream)
            Text(scoreCaption)
                .font(.caption2)
                .foregroundStyle(isCurrent ? Color.black.opacity(0.6) : .secondary)
            Text("Games \(player.legsWon)")
                .font(.caption2)
                .foregroundStyle(isCurrent ? Color.black.opacity(0.6) : .secondary)
            Text(bestScoreText(for: player.name))
                .font(.caption2)
                .foregroundStyle(isCurrent ? Color.black.opacity(0.6) : .secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(minWidth: 108, alignment: .leading)
        .background(isCurrent ? Theme.gold : Theme.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isCurrent ? Theme.gold : Color.white.opacity(0.06), lineWidth: 1)
        )
        .accessibilityIdentifier("playerCard-\(player.name)")
        .accessibilityLabel("\(player.name), \(scoreCaption) \(primaryScore(for: player))")
    }

    private var scoreCaption: String {
        switch store.settings.kind {
        case .x01: return "Left"
        case .aroundTheClock: return "Aim"
        case .cricket, .shanghai, .countUp: return "Score"
        }
    }

    private func primaryScore(for player: Player) -> String {
        switch store.settings.kind {
        case .x01: return "\(player.remaining)"
        case .aroundTheClock: return player.clockLabel
        case .cricket, .shanghai, .countUp: return "\(player.points)"
        }
    }

    private func bestScoreText(for playerName: String) -> String {
        if let score = store.bestThreeDartScore(for: playerName) {
            return "Best \(score)"
        }
        return "Best —"
    }
}
