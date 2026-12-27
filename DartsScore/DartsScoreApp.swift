import SwiftUI

@main
struct DartsScoreApp: App {
    @StateObject private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: GameStore

    var body: some View {
        if store.isShowingSetup {
            SetupView()
        } else {
            GameView()
        }
    }
}
