#if os(iOS)
@preconcurrency import ActivityKit
import Foundation

@MainActor
final class LiveActivityManager {
    static let shared = LiveActivityManager()
    private var activity: Activity<WorkoutActivityAttributes>?

    func start(for session: WorkoutSession) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let attributes = WorkoutActivityAttributes(sessionID: session.snapshot.sessionID,
                                                   dayName: session.snapshot.day.name)
        activity = try? Activity.request(attributes: attributes, content: content(for: session), pushType: nil)
    }

    func update(for session: WorkoutSession) async {
        guard let currentActivity = activity else { return }
        let currentContent = content(for: session)
        await currentActivity.update(currentContent)
    }

    func end(for session: WorkoutSession) async {
        guard let currentActivity = activity else { return }
        let finalContent = content(for: session)
        activity = nil
        await currentActivity.end(finalContent, dismissalPolicy: .after(.now.addingTimeInterval(60)))
    }

    private func content(for session: WorkoutSession) -> ActivityContent<WorkoutActivityAttributes.ContentState> {
        let state = WorkoutActivityAttributes.ContentState(
            phase: session.snapshot.phase,
            exerciseName: session.currentExercise?.name ?? "Workout Complete",
            setNumber: session.snapshot.currentRound,
            totalSets: session.currentBlock?.rounds ?? 0,
            prescription: session.currentExercise?.prescription ?? "",
            nextName: session.nextExercise?.name,
            nextPrescription: session.nextExercise?.prescription,
            timerEndDate: session.snapshot.timerEndDate
        )
        return ActivityContent(state: state, staleDate: session.snapshot.timerEndDate)
    }
}
#endif
