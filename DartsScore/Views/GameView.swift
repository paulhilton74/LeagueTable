import AVFoundation
import SwiftUI
import UIKit

struct GameView: View {
    @EnvironmentObject private var store: GameStore
    @State private var showPlayers = false
    @State private var showManual = false
    @State private var showCamera = false
    @State private var showSettings = false
    @State private var showLeague = false
    @State private var showHeatmap = false
    @State private var showCheckoutConfirm = false
    @State private var pendingManualTotal: Int?
    @State private var amendPlayer: Player?
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let landscape = proxy.size.width > proxy.size.height + 40
                ZStack {
                    Theme.background.ignoresSafeArea()
                    if landscape {
                        landscapeLayout
                    } else {
                        portraitLayout
                    }
                    if case .legWon(let winnerID) = store.phase {
                        winnerOverlay(winnerID: winnerID, matchOver: false)
                    }
                    if case .matchWon(let winnerID) = store.phase {
                        winnerOverlay(winnerID: winnerID, matchOver: true)
                    }
                    if let recordBreak = store.recordBreak, !showManual {
                        RecordBreakOverlay(record: recordBreak)
                    }
                }
            }
            .navigationTitle("Darts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .sheet(isPresented: $showPlayers) {
                PlayersSheet()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showCamera) {
                CameraScoringSheet()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showManual) {
                ManualEntrySheet(
                    onSubmitVisit: { total, finishedOnDouble in
                        store.recordManualVisit(total: total, finishedOnDouble: finishedOnDouble)
                    },
                    onNeedCheckoutConfirm: { total in
                        pendingManualTotal = total
                        showCheckoutConfirm = true
                    }
                )
                .environmentObject(store)
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showLeague) {
                LeagueTableView()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showHeatmap) {
                HeatmapView()
                    .environmentObject(store)
            }
            .sheet(item: $amendPlayer) { player in
                AmendPlayerSheet(playerID: player.id)
                    .environmentObject(store)
            }
            .alert(store.isPractice ? "Reset this practice?" : "Reset this match?", isPresented: $confirmReset) {
                Button(store.isPractice ? "Reset practice" : "Reset match", role: .destructive) {
                    store.resetCurrentMatch()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(store.isPractice
                     ? "Scores go back to the start. You stay in this practice game."
                     : "Scores go back to the start. The same players and game stay selected.")
            }
            .alert("Finished on a double?", isPresented: $showCheckoutConfirm) {
                Button("Yes, checkout") {
                    if let pendingManualTotal {
                        store.recordManualVisit(total: pendingManualTotal, finishedOnDouble: true)
                    }
                }
                Button("No, bust", role: .destructive) {
                    if let pendingManualTotal {
                        store.recordManualVisit(total: pendingManualTotal, finishedOnDouble: false)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("A checkout has to finish on a double, including the bull.")
            }
        }
    }

    private var portraitLayout: some View {
        VStack(spacing: store.players.count > 2 ? 8 : 12) {
            ScoreboardView(onSelectPlayer: { amendPlayer = $0 })
            statusBanner
            DartboardView(
                lastHit: store.visitDarts.last,
                enabled: store.phase == .throwing,
                onHit: { store.recordDart($0) }
            )
            .padding(.horizontal, 8)
            visitPanel
            actionRow
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var landscapeLayout: some View {
        HStack(alignment: .center, spacing: 16) {
            DartboardView(
                lastHit: store.visitDarts.last,
                enabled: store.phase == .throwing,
                onHit: { store.recordDart($0) }
            )
            VStack(spacing: 12) {
                ScoreboardView(onSelectPlayer: { amendPlayer = $0 })
                statusBanner
                visitPanel
                actionRow
                Spacer(minLength: 0)
            }
            .frame(maxWidth: 420)
        }
        .padding(16)
    }

    private var statusBanner: some View {
        VStack(spacing: 4) {
            Text(matchCaption)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.gold)
                .accessibilityIdentifier("matchCaption")
            Text(store.statusMessage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(store.lastVisitWasBust ? Theme.bust : Theme.cream)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("statusMessage")
            if let hint = store.checkoutHint {
                Text("Checkout: \(hint)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.gold)
                    .accessibilityIdentifier("checkoutHint")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var displayedVisitTotal: Int {
        if store.phase == .throwing {
            return store.visitTotal
        }
        return store.lastVisitTotal ?? store.visitTotal
    }

    private var visitPanel: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { index in
                    dartSlot(index)
                }
            }
            HStack {
                Text("Visit")
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(displayedVisitTotal)")
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(Theme.gold)
                    .accessibilityIdentifier("visitTotal")
            }
            if let player = store.currentPlayer {
                HStack {
                    Text(currentScoreLabel)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(currentScoreValue(for: player))
                        .font(.title.weight(.heavy).monospacedDigit())
                        .foregroundStyle(Theme.cream)
                        .accessibilityIdentifier("currentRemaining")
                }
            }
            if store.settings.kind == .cricket {
                cricketMarks
            }
        }
        .padding(12)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func dartSlot(_ index: Int) -> some View {
        let hit = store.visitDarts.indices.contains(index) ? store.visitDarts[index] : nil
        return VStack(spacing: 2) {
            Text("Dart \(index + 1)")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(hit?.shortLabel ?? "—")
                .font(.headline.monospacedDigit())
                .foregroundStyle(hit == nil ? Color.secondary : Theme.cream)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Theme.panelRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityIdentifier("dartSlot\(index + 1)")
    }

    private var actionRow: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button("Undo") { store.undo() }
                    .disabled(!store.canUndo)
                    .accessibilityIdentifier("undoButton")
                Button("Miss") { store.recordDart(.miss()) }
                    .disabled(store.phase != .throwing)
                    .accessibilityIdentifier("missButton")
                Button("Manual") { showManual = true }
                    .accessibilityIdentifier("manualButton")
                if store.phase == .visitComplete {
                    Button(store.continuesWithSamePlayer ? "Next visit" : "Next player") { store.confirmNextPlayer() }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.gold)
                        .foregroundStyle(.black)
                        .accessibilityIdentifier("nextPlayerButton")
                } else {
                    Button("End turn") { store.endVisitEarly() }
                        .disabled(store.phase != .throwing)
                        .accessibilityIdentifier("endTurnButton")
                }
            }
            Button("Camera score") { showCamera = true }
                .disabled(store.phase != .throwing)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("cameraButton")
            HStack(spacing: 8) {
                Button("Home") { store.returnToHome() }
                    .accessibilityIdentifier("homeButton")
                Button("Reset") { confirmReset = true }
                    .accessibilityIdentifier("resetMatchButton")
                Button("Heatmap") { showHeatmap = true }
                    .accessibilityIdentifier("heatmapButton")
            }
        }
        .buttonStyle(.bordered)
        .tint(Theme.cream)
        .font(.subheadline.weight(.semibold))
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
            }
            .accessibilityIdentifier("settingsButton")
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                showLeague = true
            } label: {
                Image(systemName: "trophy")
            }
            .accessibilityIdentifier("leagueButton")
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                showPlayers = true
            } label: {
                Label("Players", systemImage: "person.2")
            }
            .accessibilityIdentifier("playersButton")
        }
    }

    private var currentScoreLabel: String {
        switch store.settings.kind {
        case .x01: return "Remaining"
        case .aroundTheClock: return "Aim"
        case .cricket, .shanghai, .countUp: return "Score"
        }
    }

    private func currentScoreValue(for player: Player) -> String {
        switch store.settings.kind {
        case .x01: return "\(player.remaining)"
        case .aroundTheClock: return player.clockLabel
        case .cricket, .shanghai, .countUp: return "\(player.points)"
        }
    }

    private var cricketMarks: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(store.players) { player in
                Text("\(player.name): \(cricketLine(for: player))")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Theme.cream)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("cricketMarks")
    }

    private func cricketLine(for player: Player) -> String {
        CricketBoard.numbers.map { number in
            let label = number == 25 ? "B" : "\(number)"
            return "\(label) \(min(player.cricketMarks(for: number), 3))/3"
        }
        .joined(separator: "  ")
    }

    private var matchCaption: String {
        let format = store.settings.bestOf == 1 ? "1 game" : "Best of \(store.settings.bestOf)"
        let game = store.settings.kind == .x01 ? "\(store.settings.startingScore)" : store.settings.kind.title
        let prefix = store.isPractice ? "Practice · " : ""
        if store.settings.kind.usesCountdown {
            let finish = store.settings.doubleOut ? "Double to win" : "Straight out"
            if store.isPractice {
                return "\(prefix)\(game) · \(finish)"
            }
            return "\(game) · \(format) · First to \(store.gamesToWin) · \(finish)"
        }
        if store.isPractice {
            return "\(prefix)\(game)"
        }
        return "\(game) · \(format) · First to \(store.gamesToWin)"
    }

    private func practiceTitle(matchOver: Bool) -> String {
        if store.isPractice {
            return "Practice finished"
        }
        return matchOver ? "Match won" : "Game shot"
    }

    private func winnerOverlay(winnerID: UUID, matchOver: Bool) -> some View {
        let winner = store.players.first(where: { $0.id == winnerID })
        return ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(practiceTitle(matchOver: matchOver))
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Theme.gold)
                Text(winner?.name ?? "Winner")
                    .font(.title.weight(.bold))
                    .foregroundStyle(Theme.cream)
                Text(store.isPractice ? "Practice stays off the league table" : store.matchScoreline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("matchScoreline")
                if matchOver {
                    if store.isPractice {
                        Button("Practice again") { store.practiceAgain() }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.gold)
                            .foregroundStyle(.black)
                            .accessibilityIdentifier("practiceAgainButton")
                        Button("Home") { store.showSetupForNewMatch() }
                            .accessibilityIdentifier("newMatchButton")
                    } else {
                        Button("League table") { showLeague = true }
                            .accessibilityIdentifier("matchLeagueButton")
                        Button("New match") { store.showSetupForNewMatch() }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.gold)
                            .foregroundStyle(.black)
                            .accessibilityIdentifier("newMatchButton")
                    }
                } else {
                    Button("Next game") { store.startNextLeg() }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.gold)
                        .foregroundStyle(.black)
                        .accessibilityIdentifier("nextLegButton")
                }
                Button("Undo") { store.undo() }
                    .disabled(!store.canUndo)
            }
            .padding(28)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(24)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("winnerOverlay")
    }
}

struct RecordBreakOverlay: View {
    @EnvironmentObject private var store: GameStore
    let record: RecordBreak

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("New record!")
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Theme.gold)
                Text(record.playerName)
                    .font(.title.weight(.bold))
                    .foregroundStyle(Theme.cream)
                Text("\(record.score)")
                    .font(.system(size: 56, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(Theme.gold)
                    .accessibilityIdentifier("recordBreakScore")
                Text("Highest 3-dart score. Previous best was \(record.previousScore).")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Great") {
                    RecordShout.stop()
                    store.dismissRecordBreak()
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.gold)
                .foregroundStyle(.black)
                .accessibilityIdentifier("dismissRecordBreakButton")
            }
            .padding(28)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(24)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("recordBreakOverlay")
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            RecordShout.announce(record)
        }
    }
}

private enum RecordShout {
    private static let synthesizer = AVSpeechSynthesizer()

    static func announce(_ record: RecordBreak) {
        let message = "New record! \(record.playerName) scored \(record.score) with three darts. Previous best was \(record.previousScore)."
        UIAccessibility.post(notification: .announcement, argument: message)

        let arguments = ProcessInfo.processInfo.arguments
        guard !arguments.contains("--uitesting"), !arguments.contains("--uitesting-setup") else { return }

        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        let utterance = AVSpeechUtterance(string: message)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.volume = 1
        synthesizer.speak(utterance)
    }

    static func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
