import SwiftUI

struct ScoreboardView: View {
    @EnvironmentObject private var store: GameStore
    var onSelectPlayer: ((Player) -> Void)? = nil

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 8) {
                    ForEach(row, id: \.element.id) { item in
                        playerCard(item.element, isCurrent: item.offset == store.currentPlayerIndex)
                    }
                    if row.count == 1 {
                        Color.clear
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("scoreboard")
    }

    /// Two players sit side by side. Extra players wrap onto the next row.
    private var rows: [[(offset: Int, element: Player)]] {
        let indexed = Array(store.players.enumerated()).map { (offset: $0.offset, element: $0.element) }
        return stride(from: 0, to: indexed.count, by: 2).map { start in
            Array(indexed[start..<min(start + 2, indexed.count)])
        }
    }

    private var compact: Bool { store.players.count > 2 }

    private func playerCard(_ player: Player, isCurrent: Bool) -> some View {
        Button {
            onSelectPlayer?(player)
        } label: {
            playerCardContent(player, isCurrent: isCurrent)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("playerCard-\(player.name)")
        .accessibilityLabel("\(player.name), \(primaryScore(for: player)), Games Won \(player.legsWon), \(bestScoreText(for: player.name))")
        .accessibilityHint("Amend this player's score")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private func playerCardContent(_ player: Player, isCurrent: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 2 : 4) {
            Text(player.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isCurrent ? Color.black.opacity(0.7) : Theme.cream.opacity(0.8))
                .lineLimit(1)
            Text(primaryScore(for: player))
                .font(.system(size: compact ? 24 : 28, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(isCurrent ? Color.black : Theme.cream)
            if compact {
                Text("Games Won \(player.legsWon) · \(bestScoreText(for: player.name))")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isCurrent ? Color.black.opacity(0.65) : Theme.cream.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Text("Games Won \(player.legsWon)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isCurrent ? Color.black.opacity(0.65) : Theme.cream.opacity(0.7))
                Text(bestScoreText(for: player.name))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isCurrent ? Color.black.opacity(0.65) : Theme.cream.opacity(0.7))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, compact ? 6 : 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isCurrent ? Theme.gold : Theme.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isCurrent ? Theme.win : Color.white.opacity(0.08), lineWidth: isCurrent ? 3 : 1)
        )
        .accessibilityElement(children: .combine)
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
            return "Best Score \(score)"
        }
        return "Best Score —"
    }
}
