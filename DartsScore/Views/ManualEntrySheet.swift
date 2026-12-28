import SwiftUI

struct ManualEntrySheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss

    var onSubmitVisit: (Int, Bool) -> Void
    var onNeedCheckoutConfirm: (Int) -> Void

    @State private var mode: Mode = .dart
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
            .onAppear {
                selectedPlayerID = store.currentPlayer?.id
                remainingText = ""
                if !store.settings.kind.usesCountdown {
                    mode = .dart
                }
            }
        }
        .presentationDetents([.large])
    }

    private var canThrow: Bool { store.phase == .throwing }

    private var keypad: some View {
        ScrollView {
            VStack(spacing: 10) {
                visitSummary
                multiplierRow
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(1...20, id: \.self) { number in
                        numberKey(number)
                    }
                }
                HStack(spacing: 8) {
                    key("25", id: "manualKey-25", highlighted: isTarget(25)) {
                        store.recordDart(.outerBull)
                    }
                    .disabled(!canThrow)
                    key("Bull", id: "manualKey-bull", highlighted: isTarget(25)) {
                        store.recordDart(.innerBull)
                    }
                    .disabled(!canThrow)
                    key("Miss", id: "manualMissButton") {
                        store.recordDart(.miss())
                    }
                    .disabled(!canThrow)
                    key("Undo", id: "manualUndoButton") {
                        store.undo()
                    }
                    .disabled(!store.canUndo)
                }
                footerAction
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 16)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }

    private var visitSummary: some View {
        VStack(spacing: 8) {
            HStack {
                Text(store.currentPlayer?.name ?? "Player")
                    .font(.headline)
                    .foregroundStyle(Theme.cream)
                    .lineLimit(1)
                Spacer()
                Text("Visit \(displayedVisitTotal)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(Theme.gold)
                    .accessibilityIdentifier("manualVisitTotal")
                if let player = store.currentPlayer {
                    Text(scoreText(for: player))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(Theme.cream)
                        .accessibilityIdentifier("manualScore")
                }
            }
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { index in
                    let hit = store.visitDarts.indices.contains(index) ? store.visitDarts[index] : nil
                    let isLast = index == store.visitDarts.count - 1
                    Text(hit?.shortLabel ?? "Dart \(index + 1)")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(hit == nil ? Color.secondary : Theme.cream)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Theme.panelRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(isLast ? Theme.gold : Color.clear, lineWidth: 2)
                        )
                        .accessibilityIdentifier("manualDartSlot\(index + 1)")
                }
            }
            Text(store.statusMessage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(store.lastVisitWasBust ? Theme.bust : Theme.cream.opacity(0.75))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .accessibilityIdentifier("manualStatus")
        }
        .padding(10)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var multiplierRow: some View {
        let dart = store.replaceableDart
        return VStack(spacing: 6) {
            Text(dart == nil
                 ? "Tap a number, then tap Double or Triple if needed."
                 : "Change the last dart:")
                .font(.caption)
                .foregroundStyle(Theme.cream.opacity(0.7))
            HStack(spacing: 8) {
                ForEach(DartMultiplier.allCases) { multiplier in
                    let available = dart.map { !($0.segment == 25 && multiplier == .triple) } ?? false
                    let selected = dart?.multiplier == multiplier
                    let points = dart.map { DartHit(segment: $0.segment, multiplier: multiplier).points }
                    Button {
                        store.changeLastDart(to: multiplier)
                    } label: {
                        VStack(spacing: 1) {
                            Text(multiplier.title)
                                .font(.subheadline.weight(.bold))
                            Text(available ? "\(points ?? 0)" : "—")
                                .font(.caption.monospacedDigit())
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(selected ? Color.black : Theme.cream)
                        .background(selected ? Theme.gold : Theme.panelRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .opacity(available ? 1 : 0.4)
                    }
                    .buttonStyle(.plain)
                    .disabled(!available)
                    .accessibilityIdentifier("manualMultiplier-\(multiplier.title)")
                    .accessibilityLabel(multiplier.title)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private func numberKey(_ number: Int) -> some View {
        key("\(number)", id: "manualKey-\(number)", highlighted: isTarget(number)) {
            store.recordDart(.single(number))
        }
        .disabled(!canThrow)
    }

    private func key(_ title: String, id: String, highlighted: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.title3.weight(.bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(Theme.cream)
                .background(Theme.panelRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(highlighted ? Theme.gold : Color.white.opacity(0.06), lineWidth: highlighted ? 2 : 1)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(KeypadButtonStyle())
        .accessibilityIdentifier(id)
    }

    @ViewBuilder
    private var footerAction: some View {
        if store.phase == .visitComplete {
            Button {
                store.confirmNextPlayer()
            } label: {
                Text(store.continuesWithSamePlayer ? "Next visit" : "Next player")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.gold)
            .foregroundStyle(.black)
            .accessibilityIdentifier("manualNextPlayerButton")
        } else if !canThrow {
            Button {
                dismiss()
            } label: {
                Text("Done")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.gold)
            .foregroundStyle(.black)
            .accessibilityIdentifier("manualDoneButton")
        }
    }

    private var displayedVisitTotal: Int {
        canThrow ? store.visitTotal : (store.lastVisitTotal ?? store.visitTotal)
    }

    private func scoreText(for player: Player) -> String {
        switch store.settings.kind {
        case .x01: return "Remaining \(player.remaining)"
        case .aroundTheClock: return "Aim \(player.clockLabel)"
        case .shanghai: return "Aim \(store.shanghaiTarget) · \(player.points)"
        case .cricket, .countUp: return "Score \(player.points)"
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
