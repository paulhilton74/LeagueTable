import SwiftUI

struct LeagueTableView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Overall") {
                    if store.leagueStandings.isEmpty {
                        Text("No players yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(store.leagueStandings.enumerated()), id: \.element.id) { index, row in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("\(index + 1). \(row.playerName)")
                                        .font(.headline)
                                    Spacer()
                                    Text("\(row.matchesWon) \(row.matchesWon == 1 ? "match" : "matches")")
                                        .foregroundStyle(Theme.gold)
                                }
                                Text("Games won \(row.gamesWon) · Games played \(row.gamesPlayed) · Matches played \(row.matchesPlayed)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(highScoreLine(for: row.playerName))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if !row.matchesWonByBestOf.isEmpty {
                                    Text(bestOfSummary(row))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                            .accessibilityIdentifier("leagueRow-\(row.playerName)")
                        }
                    }
                }

                Section("Completed matches") {
                    if store.league.matches.isEmpty {
                        Text("Finished matches will appear here.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.league.matches) { match in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(match.winnerName) won · \(match.gameKind.title) · Best of \(match.bestOf)")
                                    .font(.subheadline.weight(.semibold))
                                Text(scoreline(match))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(matchDetail(match))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .accessibilityIdentifier("leagueMatch-\(match.winnerName)")
                        }
                    }
                }
            }
            .navigationTitle("League table")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("leagueDoneButton")
                }
            }
        }
    }

    private func highScoreLine(for playerName: String) -> String {
        if let score = store.bestThreeDartScore(for: playerName) {
            return "Best 3 darts: \(score)"
        }
        return "Best 3 darts: —"
    }

    private func bestOfSummary(_ row: LeagueStanding) -> String {
        row.matchesWonByBestOf
            .sorted { $0.key < $1.key }
            .map { "Best of \($0.key): \($0.value) won" }
            .joined(separator: " · ")
    }

    private func matchDetail(_ match: MatchRecord) -> String {
        if match.gameKind.usesCountdown {
            return "\(match.startingScore) · \(match.doubleOut ? "Double to win" : "Straight out")"
        }
        return match.gameKind.summary
    }

    private func scoreline(_ match: MatchRecord) -> String {
        match.scores
            .map { "\($0.playerName) \($0.gamesWon)" }
            .joined(separator: " – ")
    }
}
