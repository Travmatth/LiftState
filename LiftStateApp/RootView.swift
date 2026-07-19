import SwiftUI

struct RootView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        TabView {
            NavigationStack { PlansView() }
                .tabItem { Label("Plans", systemImage: "list.bullet.rectangle") }
            NavigationStack { HistoryView() }
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
        }
        .fullScreenCover(isPresented: Binding(
            get: { store.activeSession != nil },
            set: { _ in }
        )) {
            if let session = store.activeSession { ActiveWorkoutView(session: session) }
        }
    }
}

