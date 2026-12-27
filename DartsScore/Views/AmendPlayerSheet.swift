import SwiftUI

struct AmendPlayerSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss

    let playerID: UUID

    @State private var scoreText = ""
    @State private var clockTarget = 1

    var body: some View {
        NavigationStack {
            Form {
                if let player {
                    Section(player.name) {
                        Text(currentDescription(for: player))
                            .foregroundStyle(.secondary)
                    }

                    Section("Amend score") {
                        switch store.settings.kind {
                        case .x01:
                            TextField("Remaining score", text: $scoreText)
                                .keyboardType(.numberPad)
                                .accessibilityIdentifier("amendScoreField")
                        case .aroundTheClock:
                            Picker("Aiming at", selection: $clockTarget) {
                                ForEach(1...20, id: \.self) { value in
                                    Text("\(value)").tag(value)
                                }
                                Text("Bull").tag(25)
                            }
                            .accessibilityIdentifier("amendClockPicker")
                        case .cricket, .shanghai, .countUp:
                            TextField("Score", text: $scoreText)
                                .keyboardType(.numberPad)
                                .accessibilityIdentifier("amendScoreField")
                        }

                        Button("Save score") {
                            save()
                        }
                        .disabled(!canSave)
                        .accessibilityIdentifier("saveAmendButton")
                    }
                }

                Section {
                    Button("Undo last score") {
                        store.undo()
                        dismiss()
                    }
                    .disabled(!store.canUndo)
                    .accessibilityIdentifier("amendUndoButton")
                } footer: {
                    Text("Tap a player to correct their score, or undo the last dart.")
                }
            }
            .navigationTitle("Amend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .accessibilityIdentifier("amendCloseButton")
                }
            }
            .onAppear(perform: loadCurrentValues)
        }
        .presentationDetents([.medium, .large])
    }

    private var player: Player? {
        store.players.first(where: { $0.id == playerID })
    }

    private var canSave: Bool {
        if store.settings.kind == .aroundTheClock { return true }
        return Int(scoreText) != nil
    }

    private func currentDescription(for player: Player) -> String {
        switch store.settings.kind {
        case .x01:
            return "Remaining \(player.remaining)"
        case .aroundTheClock:
            return "Aiming at \(player.clockLabel)"
        case .cricket, .shanghai, .countUp:
            return "Score \(player.points)"
        }
    }

    private func loadCurrentValues() {
        guard let player else { return }
        switch store.settings.kind {
        case .x01:
            scoreText = "\(player.remaining)"
        case .aroundTheClock:
            clockTarget = player.clockTarget >= 25 ? 25 : player.clockTarget
        case .cricket, .shanghai, .countUp:
            scoreText = "\(player.points)"
        }
    }

    private func save() {
        switch store.settings.kind {
        case .x01:
            guard let value = Int(scoreText) else { return }
            store.adjustRemaining(for: playerID, to: value)
        case .aroundTheClock:
            store.adjustClockTarget(for: playerID, to: clockTarget)
        case .cricket, .shanghai, .countUp:
            guard let value = Int(scoreText) else { return }
            store.adjustPoints(for: playerID, to: value)
        }
        dismiss()
    }
}
