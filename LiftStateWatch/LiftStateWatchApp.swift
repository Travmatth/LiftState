import SwiftUI

@main
struct LiftStateWatchApp: App {
    @State private var model = WatchWorkoutModel()

    var body: some Scene {
        WindowGroup { WatchRootView().environment(model) }
    }
}

