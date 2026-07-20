import Foundation
import Observation

@MainActor @Observable
final class AppStore {
    var plans: [WorkoutPlan] = [] { didSet { savePlans() } }
    var history: [WorkoutRecord] = [] { didSet { saveHistory() } }
    var activeSession: WorkoutSession?
    var plansNavigationID = UUID()

    private let plansURL: URL
    private let historyURL: URL
    private let sessionURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private var liveActivityCommandObserver: NSObjectProtocol?

    init(directory: URL? = nil) {
        let base = directory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appending(path: "LiftState", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        plansURL = base.appending(path: "plans.json")
        historyURL = base.appending(path: "history.json")
        sessionURL = base.appending(path: "active-session.json")
        plans = load([WorkoutPlan].self, from: plansURL) ?? [.sample]
        history = (load([WorkoutRecord].self, from: historyURL) ?? [])
            .sorted { $0.completedAt > $1.completedAt }
        if let snapshot = load(SessionSnapshot.self, from: sessionURL), snapshot.phase != .completed {
            attach(WorkoutSession(snapshot: snapshot))
        }
        liveActivityCommandObserver = NotificationCenter.default.addObserver(
            forName: .workoutLiveActivityCommand,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let command = notification.userInfo?["command"] as? String
            let sessionID = notification.userInfo?["sessionID"] as? String
            Task { @MainActor [weak self] in
                self?.handleWorkoutCommand(command, sessionID: sessionID)
            }
        }
    }

    func start(plan: WorkoutPlan, day: WorkoutDay) {
        let session = WorkoutSession(planName: plan.name, day: day)
        attach(session)
#if os(iOS)
        Task { await LiveActivityManager.shared.start(for: session) }
#endif
    }

    func completeSession() {
        guard let session = activeSession else { return }
#if os(iOS)
        Task { await LiveActivityManager.shared.end(for: session) }
#endif
        history.append(session.record())
        history.sort { $0.completedAt > $1.completedAt }
        activeSession = nil
        try? FileManager.default.removeItem(at: sessionURL)
    }

    func discardSession() {
        guard let session = activeSession else { return }
#if os(iOS)
        Task { await LiveActivityManager.shared.end(for: session) }
        PhoneConnectivity.shared.onCommand = nil
#endif
        activeSession = nil
        plansNavigationID = UUID()
        try? FileManager.default.removeItem(at: sessionURL)
    }

    @discardableResult
    func addDay(to planID: UUID) -> UUID? {
        guard let index = plans.firstIndex(where: { $0.id == planID }) else { return nil }
        let day = WorkoutDay(name: "New Day", blocks: [])
        plans[index].days.append(day)
        return day.id
    }

    @discardableResult
    func createPlan() -> UUID {
        let plan = WorkoutPlan(name: "New Workout Plan", days: [])
        plans.append(plan)
        return plan.id
    }

    func renamePlan(_ planID: UUID, to name: String) {
        guard let index = plans.firstIndex(where: { $0.id == planID }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        plans[index].name = trimmed
        plans[index].updatedAt = .now
    }

    @discardableResult
    func duplicatePlan(_ planID: UUID) -> UUID? {
        guard var copy = plans.first(where: { $0.id == planID }) else { return nil }
        copy.id = UUID()
        copy.name += " Copy"
        copy.updatedAt = .now
        for dayIndex in copy.days.indices {
            copy.days[dayIndex].id = UUID()
            for blockIndex in copy.days[dayIndex].blocks.indices {
                copy.days[dayIndex].blocks[blockIndex].id = UUID()
                for exerciseIndex in copy.days[dayIndex].blocks[blockIndex].exercises.indices {
                    copy.days[dayIndex].blocks[blockIndex].exercises[exerciseIndex].id = UUID()
                }
            }
        }
        plans.append(copy)
        return copy.id
    }

    func deleteDay(_ dayID: UUID, from planID: UUID) {
        guard let planIndex = plans.firstIndex(where: { $0.id == planID }) else { return }
        plans[planIndex].days.removeAll { $0.id == dayID }
    }

    func deleteExercise(named name: String) {
        for planIndex in plans.indices {
            for dayIndex in plans[planIndex].days.indices {
                for blockIndex in plans[planIndex].days[dayIndex].blocks.indices {
                    plans[planIndex].days[dayIndex].blocks[blockIndex].exercises.removeAll {
                        $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame
                    }
                }
                plans[planIndex].days[dayIndex].blocks.removeAll { $0.exercises.isEmpty }
            }
        }
    }

    func deleteExercise(_ exerciseID: UUID, from blockID: UUID, in dayID: UUID, planID: UUID) {
        guard let planIndex = plans.firstIndex(where: { $0.id == planID }),
              let dayIndex = plans[planIndex].days.firstIndex(where: { $0.id == dayID }),
              let blockIndex = plans[planIndex].days[dayIndex].blocks.firstIndex(where: { $0.id == blockID }) else {
            return
        }
        plans[planIndex].days[dayIndex].blocks[blockIndex].exercises.removeAll { $0.id == exerciseID }
        if plans[planIndex].days[dayIndex].blocks[blockIndex].exercises.isEmpty {
            plans[planIndex].days[dayIndex].blocks.remove(at: blockIndex)
        }
    }

    func addExercise(_ exercise: Exercise, to blockID: UUID, in dayID: UUID, planID: UUID) {
        guard let planIndex = plans.firstIndex(where: { $0.id == planID }),
              let dayIndex = plans[planIndex].days.firstIndex(where: { $0.id == dayID }),
              let blockIndex = plans[planIndex].days[dayIndex].blocks.firstIndex(where: { $0.id == blockID }) else {
            return
        }
        plans[planIndex].days[dayIndex].blocks[blockIndex].exercises.append(exercise)
    }

    func updateExercise(_ exerciseID: UUID, with exercise: Exercise, in blockID: UUID, dayID: UUID, planID: UUID) {
        guard let planIndex = plans.firstIndex(where: { $0.id == planID }),
              let dayIndex = plans[planIndex].days.firstIndex(where: { $0.id == dayID }),
              let blockIndex = plans[planIndex].days[dayIndex].blocks.firstIndex(where: { $0.id == blockID }),
              let exerciseIndex = plans[planIndex].days[dayIndex].blocks[blockIndex].exercises.firstIndex(where: { $0.id == exerciseID }) else {
            return
        }
        var updatedExercise = exercise
        updatedExercise.id = exerciseID
        plans[planIndex].days[dayIndex].blocks[blockIndex].exercises[exerciseIndex] = updatedExercise
    }

    func addBlock(_ kind: BlockKind, to dayID: UUID, in planID: UUID) {
        guard let planIndex = plans.firstIndex(where: { $0.id == planID }),
              let dayIndex = plans[planIndex].days.firstIndex(where: { $0.id == dayID }) else { return }
        let exercise = Exercise(name: "",
                                targetReps: kind == .timed ? 0 : 8, targetWeight: 0,
                                duration: kind == .timed ? 45 : nil)
        plans[planIndex].days[dayIndex].blocks.append(
            ExerciseBlock(kind: kind, exercises: [exercise], rounds: 3, restSeconds: kind == .timed ? 0 : 60)
        )
    }

    private func attach(_ session: WorkoutSession) {
        activeSession = session
        session.onChange = { [weak self, weak session] snapshot in
            guard let self else { return }
            self.save(snapshot, to: self.sessionURL)
#if os(iOS)
            PhoneConnectivity.shared.send(snapshot)
            if let session { Task { await LiveActivityManager.shared.update(for: session) } }
#endif
        }
        save(session.snapshot, to: sessionURL)
#if os(iOS)
        PhoneConnectivity.shared.activate()
        PhoneConnectivity.shared.onCommand = { [weak session] command in
            guard let session else { return }
            switch command {
            case "complete": session.completeCurrent()
            case "skip": session.skipTimer()
            case "add30": session.addTime(30)
            default: break
            }
        }
        PhoneConnectivity.shared.send(session.snapshot)
#endif
    }

    private func handleWorkoutCommand(_ command: String?, sessionID: String?) {
        guard let session = activeSession,
              session.snapshot.sessionID.uuidString == sessionID else { return }
        switch command {
        case "complete": session.completeCurrent()
        case "skip": session.skipTimer()
        case "add30": session.addTime(30)
        default: break
        }
    }

    private func savePlans() { save(plans, to: plansURL) }
    private func saveHistory() { save(history, to: historyURL) }

    private func save<T: Encodable>(_ value: T, to url: URL?) {
        guard let url, let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private func load<T: Decodable>(_ type: T.Type, from url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(type, from: data)
    }
}
