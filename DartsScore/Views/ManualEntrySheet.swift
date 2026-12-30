import SwiftUI

struct ManualEntrySheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss

    var onSubmitVisit: (Int, Bool) -> Void
    var onNeedCheckoutConfirm: (Int) -> Void

    @State private var mode: Mode = .dart
    @State private var multiplier: DartMultiplier = .single
    @State private var visitText = ""
    @State private var remainingText = ""
    @State private var selectedPlayerID: UUID?

    private enum Mode: String, CaseIterable, Identifiable {
        case dart = "Dart"
        case visit = "Visit"
        case adjust = "Adjust"
        var id: String { rawValue }
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if store.settings.kind.usesCountdown {
                    Picker("Entry", selection: $mode) {
                        ForEach(Mode.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .accessibilityIdentifier("manualModePicker")
                }

                switch mode {
                case .dart:
                    keypad
                case .visit:
                    Form { visitSection }
                case .adjust:
                    Form { adjustSection }
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Manual entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .accessibilityIdentifier("manualCloseButton")
                }
            }
            .onChange(of: store.phase) { _, phase in
                switch phase {
                case .legWon, .matchWon: dismiss()
                case .throwing, .visitComplete: break
                }
            }
            .onAppear {
                selectedPlayerID = store.currentPlayer?.id
                remainingText = ""
                if !store.settings.kind.usesCountdown {
                    mode = .dart
                }
            }
        }
        .overlay {
            if let record = store.recordBreak {
                RecordBreakOverlay(record: record)
            }
        }
        .presentationDetents([.large])
    }

    private var canThrow: Bool { store.phase == .throwing }

    private var keypad: some View {
        ScrollView {
            VStack(spacing: 10) {
                playerScores
                Text(store.statusMessage)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(store.lastVisitWasBust ? Theme.bust : Theme.gold)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .accessibilityIdentifier("manualStatus")
                visitBar
                bedRow
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(1...20, id: \.self) { number in
                        numberKey(number)
                    }
                }
                HStack(spacing: 8) {
                    key("Undo", id: "manualUndoButton") {
                        multiplier = .single
                        store.undo()
                    }
                    .disabled(!store.canUndo)
                    key("Miss", id: "manualMissButton") { enter(.miss()) }
                        .disabled(!canThrow)
                    if store.settings.kind.usesCountdown {
                        key("Bust", id: "manualBustButton", fill: Theme.bust) {
                            multiplier = .single
                            store.bustAndAdvance()
                        }
                        .disabled(!canThrow)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 16)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }

    /// Scores a dart, then goes back to Single ready for the next one.
    private func enter(_ hit: DartHit) {
        multiplier = .single
        store.recordDart(hit)
    }

    private var playerScores: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: min(max(store.players.count, 1), 2)), spacing: 8) {
            ForEach(Array(store.players.enumerated()), id: \.element.id) { index, player in
                let isCurrent = index == store.currentPlayerIndex
                HStack {
                    Text(player.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(scoreText(for: player))
                        .font(.title2.weight(.heavy).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .foregroundStyle(isCurrent ? Color.black : Theme.cream)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(isCurrent ? Theme.gold : Theme.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(player.name), \(scoreText(for: player))")
                .accessibilityAddTraits(isCurrent ? .isSelected : [])
                .accessibilityIdentifier("manualPlayer-\(player.name)")
            }
        }
    }

    private var visitBar: some View {
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                let hit = store.visitDarts.indices.contains(index) ? store.visitDarts[index] : nil
                let isNext = canThrow && index == store.visitDarts.count
                Text(hit?.shortLabel ?? "Dart \(index + 1)")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(hit == nil ? Color.secondary : Theme.cream)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.panelRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(isNext ? Theme.gold : Color.clear, lineWidth: 2)
                    )
                    .accessibilityIdentifier("manualDartSlot\(index + 1)")
            }
            Text("\(displayedVisitTotal)")
                .font(.title3.weight(.heavy).monospacedDigit())
                .foregroundStyle(Theme.gold)
                .frame(minWidth: 42)
                .accessibilityIdentifier("manualVisitTotal")
            Button {
                multiplier = .single
                store.confirmNextPlayer()
            } label: {
                Text(store.continuesWithSamePlayer ? "Next visit" : "Next player")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.black)
                    .frame(width: 104, height: 44)
                    .background(Theme.win, in: Capsule())
            }
            .buttonStyle(KeypadButtonStyle())
            .disabled(store.phase != .visitComplete)
            .accessibilityIdentifier("manualNextPlayerButton")
        }
        .padding(8)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    /// Single, Double, and Triple choose what the next number scores. Bull and Outer score straight away.
    private var bedRow: some View {
        HStack(spacing: 8) {
            ForEach(DartMultiplier.allCases) { option in
                let selected = multiplier == option
                Button {
                    multiplier = option
                } label: {
                    Text(option.title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(selected ? Color.black : Theme.cream)
                        .background(selected ? Theme.gold : Theme.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(KeypadButtonStyle())
                .disabled(!canThrow)
                .accessibilityIdentifier("manualMultiplier-\(option.title)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            bullKey("Bull", points: 50, id: "manualKey-bull", hit: .innerBull)
            bullKey("Outer", points: 25, id: "manualKey-25", hit: .outerBull)
        }
    }

    private func bullKey(_ title: String, points: Int, id: String, hit: DartHit) -> some View {
        Button {
            enter(hit)
        } label: {
            VStack(spacing: 0) {
                Text(title).font(.subheadline.weight(.bold))
                Text("\(points)").font(.caption.weight(.semibold).monospacedDigit())
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(Theme.cream)
            .background(Theme.panelRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isTarget(25) ? Theme.gold : Color.white.opacity(0.06), lineWidth: isTarget(25) ? 2 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(KeypadButtonStyle())
        .disabled(!canThrow)
        .accessibilityLabel("\(title) \(points)")
        .accessibilityIdentifier(id)
    }

    private func numberKey(_ number: Int) -> some View {
        key("\(multiplier.prefix)\(number)", id: "manualKey-\(number)", highlighted: isTarget(number)) {
            enter(DartHit(segment: number, multiplier: multiplier))
        }
        .disabled(!canThrow)
    }

    private func key(_ title: String, id: String, highlighted: Bool = false, fill: Color = Theme.panelRaised, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.title3.weight(.bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 52)
                .foregroundStyle(Theme.cream)
                .background(fill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(highlighted ? Theme.gold : Color.white.opacity(0.06), lineWidth: highlighted ? 2 : 1)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(KeypadButtonStyle())
        .accessibilityIdentifier(id)
    }

    private var displayedVisitTotal: Int {
        canThrow ? store.visitTotal : (store.lastVisitTotal ?? store.visitTotal)
    }

    private func scoreText(for player: Player) -> String {
        switch store.settings.kind {
        case .x01: return "\(player.remaining)"
        case .aroundTheClock: return "Aim \(player.clockLabel)"
        case .shanghai: return "Aim \(store.shanghaiTarget) · \(player.points)"
        case .cricket, .countUp: return "\(player.points)"
        }
    }

    private func isTarget(_ number: Int) -> Bool {
        switch store.settings.kind {
        case .aroundTheClock:
            guard let target = store.currentPlayer?.clockTarget else { return false }
            return number == 25 ? target >= 25 : target == number
        case .shanghai:
            return number == store.shanghaiTarget
        case .x01, .cricket, .countUp:
            return false
        }
    }

    private var visitSection: some View {
        Section("Enter the visit total") {
            TextField("0 to 180", text: $visitText)
                .keyboardType(.numberPad)
                .accessibilityIdentifier("visitTotalField")
            Button("Apply visit") {
                applyVisit()
            }
            .disabled(parsedVisit == nil || store.phase != .throwing)
            .accessibilityIdentifier("applyVisitButton")
        }
    }

    private var adjustSection: some View {
        Section("Set a player's remaining score") {
            Picker("Player", selection: $selectedPlayerID) {
                ForEach(store.players) { player in
                    Text(player.name).tag(Optional(player.id))
                }
            }
            TextField("New remaining score", text: $remainingText)
                .keyboardType(.numberPad)
                .accessibilityIdentifier("adjustRemainingField")
            Button("Set remaining") {
                guard let selectedPlayerID, let value = Int(remainingText) else { return }
                store.adjustRemaining(for: selectedPlayerID, to: value)
                dismiss()
            }
            .disabled(Int(remainingText) == nil)
            .accessibilityIdentifier("setRemainingButton")
        }
    }

    private var parsedVisit: Int? {
        guard let value = Int(visitText), (0...180).contains(value) else { return nil }
        return value
    }

    private func applyVisit() {
        guard let total = parsedVisit, let remaining = store.currentPlayer?.remaining else { return }
        if store.settings.doubleOut, remaining - total == 0 {
            dismiss()
            onNeedCheckoutConfirm(total)
        } else {
            onSubmitVisit(total, false)
            dismiss()
        }
    }
}

private struct KeypadButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.35)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}
