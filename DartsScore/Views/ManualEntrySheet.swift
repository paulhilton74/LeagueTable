import SwiftUI

struct ManualEntrySheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss

    var onSubmitVisit: (Int, Bool) -> Void
    var onNeedCheckoutConfirm: (Int) -> Void

    @State private var mode: Mode = .dart
    @State private var segment = 20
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

    var body: some View {
        NavigationStack {
            Form {
                if store.settings.kind.usesCountdown {
                    Picker("Entry", selection: $mode) {
                        ForEach(Mode.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("manualModePicker")
                }

                switch mode {
                case .dart:
                    dartSection
                case .visit:
                    visitSection
                case .adjust:
                    adjustSection
                }
            }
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
        .presentationDetents([.medium, .large])
    }

    private var dartSection: some View {
        Section("Record one dart") {
            Picker("Score", selection: $segment) {
                ForEach(1...20, id: \.self) { value in
                    Text("\(value)").tag(value)
                }
                Text("Bull").tag(25)
            }
            .accessibilityIdentifier("manualSegmentPicker")

            Picker("Ring", selection: $multiplier) {
                Text("Single").tag(DartMultiplier.single)
                Text("Double").tag(DartMultiplier.double)
                if segment != 25 {
                    Text("Triple").tag(DartMultiplier.triple)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: segment) { _, newValue in
                if newValue == 25, multiplier == .triple {
                    multiplier = .double
                }
            }

            Button("Miss") {
                store.recordDart(.miss())
                dismiss()
            }

            Button("Add dart") {
                store.recordDart(manualHit)
                dismiss()
            }
            .disabled(store.phase != .throwing)
            .accessibilityIdentifier("addManualDartButton")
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

    private var manualHit: DartHit {
        if segment == 25 {
            return multiplier == .double ? .innerBull : .outerBull
        }
        return DartHit(segment: segment, multiplier: multiplier)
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
