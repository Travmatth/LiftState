import SwiftUI

struct RootView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        TabView {
            NavigationStack { PlansView() }
                .tabItem { Label("Plans", systemImage: "calendar") }
            NavigationStack { HistoryView() }
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
            NavigationStack { ExerciseLibraryView() }
                .tabItem { Label("Exercises", systemImage: "figure.strengthtraining.traditional") }
            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(LiftTheme.blue)
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: Binding(
            get: { store.activeSession != nil },
            set: { _ in }
        )) {
            if let session = store.activeSession { ActiveWorkoutView(session: session) }
        }
    }
}

enum LiftTheme {
    static let background = Color(red: 0.035, green: 0.043, blue: 0.052)
    static let card = Color(red: 0.095, green: 0.105, blue: 0.12)
    static let raised = Color(red: 0.13, green: 0.14, blue: 0.16)
    static let blue = Color(red: 0.22, green: 0.45, blue: 0.98)
    static let red = Color(red: 1.0, green: 0.28, blue: 0.25)
    static let green = Color(red: 0.42, green: 0.82, blue: 0.27)
}

struct LiftCard<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            content
        }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LiftTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.05)))
    }
}

struct ExerciseLibraryView: View {
    @Environment(AppStore.self) private var store
    private var exercises: [Exercise] {
        var seen = Set<String>()
        return store.plans.flatMap(\.days).flatMap(\.blocks).flatMap(\.exercises)
            .filter { seen.insert($0.name.lowercased()).inserted }
            .sorted { $0.name < $1.name }
    }
    var body: some View {
        List(exercises) { exercise in
            NavigationLink {
                ExerciseHistoryView(exercise: exercise)
            } label: {
                Label(exercise.name, systemImage: "dumbbell.fill")
            }
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                Button(role: .destructive) { store.deleteExercise(named: exercise.name) } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
        .scrollContentBackground(.hidden).background(LiftTheme.background)
        .navigationTitle("Exercises")
    }
}

struct SettingsView: View {
    var body: some View {
        List {
            Section("Workout") {
                Label("Health Access", systemImage: "heart.fill")
                Label("Timer & Haptics", systemImage: "timer")
                Label("Units: Pounds", systemImage: "scalemass")
            }
            Section("About") { LabeledContent("Version", value: "1.0") }
        }
        .scrollContentBackground(.hidden).background(LiftTheme.background)
        .navigationTitle("Settings")
    }
}
