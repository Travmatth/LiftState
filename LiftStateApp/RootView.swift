import SwiftUI
import HealthKit

struct RootView: View {
    @Environment(AppStore.self) private var store
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { PlansView() }
                .id(store.plansNavigationID)
                .tabItem { Label("Plans", systemImage: "calendar") }
                .tag(0)
            NavigationStack { HistoryView() }
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
                .tag(1)
            NavigationStack { ExerciseLibraryView() }
                .tabItem { Label("Exercises", systemImage: "figure.strengthtraining.traditional") }
                .tag(2)
            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(3)
        }
        .tint(LiftTheme.blue)
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: Binding(
            get: { store.activeSession != nil },
            set: { _ in }
        )) {
            if let session = store.activeSession { ActiveWorkoutView(session: session) }
        }
        .onChange(of: store.activeSession != nil) { wasActive, isActive in
            if wasActive && !isActive { selectedTab = 0 }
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
    @State private var pendingDeletionName: String?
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
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) { pendingDeletionName = exercise.name } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
        .scrollContentBackground(.hidden).background(LiftTheme.background)
        .navigationTitle("Exercises")
        .confirmationDialog(
            "Delete \(pendingDeletionName ?? "Exercise")?",
            isPresented: Binding(
                get: { pendingDeletionName != nil },
                set: { if !$0 { pendingDeletionName = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let pendingDeletionName {
                    store.deleteExercise(named: pendingDeletionName)
                }
                pendingDeletionName = nil
            }
            Button("Cancel", role: .cancel) { pendingDeletionName = nil }
        } message: {
            Text("This removes the exercise from every workout plan. This action cannot be undone.")
        }
    }
}

struct SettingsView: View {
    @AppStorage("weightUnit") private var weightUnit = "lb"
    var body: some View {
        List {
            Section("Workout") {
                NavigationLink {
                    HealthAccessView()
                } label: {
                    Label("Health Access", systemImage: "heart.fill")
                }
                NavigationLink {
                    TimerHapticsSettingsView()
                } label: {
                    Label("Timer & Haptics", systemImage: "timer")
                }
                NavigationLink {
                    UnitsSettingsView()
                } label: {
                    LabeledContent {
                        Text(weightUnit == "kg" ? "Kilograms" : "Pounds").foregroundStyle(.secondary)
                    } label: {
                        Label("Units", systemImage: "scalemass")
                    }
                }
            }
            Section("About") { LabeledContent("Version", value: "1.0") }
        }
        .scrollContentBackground(.hidden).background(LiftTheme.background)
        .navigationTitle("Settings")
    }
}

private struct HealthAccessView: View {
    @State private var status = "Not requested"
    @State private var requesting = false
    private let healthStore = HKHealthStore()

    var body: some View {
        Form {
            Section {
                Label(status, systemImage: status == "Access requested" ? "checkmark.circle.fill" : "heart")
                    .foregroundStyle(status == "Access requested" ? LiftTheme.green : .primary)
                Button {
                    requestAccess()
                } label: {
                    HStack {
                        Text("Request Health Access")
                        Spacer()
                        if requesting { ProgressView() }
                    }
                }.disabled(requesting || !HKHealthStore.isHealthDataAvailable())
            } footer: {
                Text("LiftState uses HealthKit only to save completed workouts. Plans and set history remain in LiftState.")
            }
        }
        .scrollContentBackground(.hidden).background(LiftTheme.background)
        .navigationTitle("Health Access")
        .onAppear { refreshStatus() }
    }

    private func refreshStatus() {
        guard HKHealthStore.isHealthDataAvailable() else { status = "Health data unavailable"; return }
        switch healthStore.authorizationStatus(for: .workoutType()) {
        case .sharingAuthorized: status = "Workout saving allowed"
        case .sharingDenied: status = "Workout saving not allowed"
        case .notDetermined: status = "Not requested"
        @unknown default: status = "Unknown"
        }
    }

    private func requestAccess() {
        requesting = true
        let workout = HKObjectType.workoutType()
        healthStore.requestAuthorization(toShare: [workout], read: [workout]) { _, _ in
            DispatchQueue.main.async {
                requesting = false
                refreshStatus()
                if status == "Not requested" { status = "Access requested" }
            }
        }
    }
}

private struct TimerHapticsSettingsView: View {
    @AppStorage("restHapticsEnabled") private var restHapticsEnabled = true
    @AppStorage("autoStartRestEnabled") private var autoStartRestEnabled = true
    @AppStorage("timerSoundEnabled") private var timerSoundEnabled = true
    @AppStorage("addTimeSeconds") private var addTimeSeconds = 30

    var body: some View {
        Form {
            Section("Rest Timer") {
                Toggle("Start automatically", isOn: $autoStartRestEnabled)
                Toggle("Haptic at zero", isOn: $restHapticsEnabled)
                Toggle("Sound at zero", isOn: $timerSoundEnabled)
            }
            Section("Add Time Button") {
                Picker("Amount", selection: $addTimeSeconds) {
                    Text("15 seconds").tag(15)
                    Text("30 seconds").tag(30)
                    Text("60 seconds").tag(60)
                }
            }
        }
        .scrollContentBackground(.hidden).background(LiftTheme.background)
        .navigationTitle("Timer & Haptics")
    }
}

private struct UnitsSettingsView: View {
    @AppStorage("weightUnit") private var weightUnit = "lb"
    var body: some View {
        List {
            unitRow("Pounds", value: "lb")
            unitRow("Kilograms", value: "kg")
        }
        .scrollContentBackground(.hidden).background(LiftTheme.background)
        .navigationTitle("Units")
    }

    private func unitRow(_ title: String, value: String) -> some View {
        Button { weightUnit = value } label: {
            HStack {
                Text(title).foregroundStyle(.primary)
                Spacer()
                if weightUnit == value { Image(systemName: "checkmark").foregroundStyle(LiftTheme.blue) }
            }
        }
    }
}
