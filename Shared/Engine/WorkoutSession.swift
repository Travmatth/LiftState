import Foundation
import Observation

struct SessionSnapshot: Codable, Hashable, Sendable {
    var sessionID: UUID
    var planName: String
    var day: WorkoutDay
    var startedAt: Date
    var currentBlockIndex: Int
    var currentExerciseIndex: Int
    var currentRound: Int
    var phase: WorkoutPhase
    var timerEndDate: Date?
    var completedSets: [CompletedSet]
    var progressionByExerciseID: [UUID: ProgressionIntent]?
}

@MainActor @Observable
final class WorkoutSession {
    private(set) var snapshot: SessionSnapshot
    var onChange: ((SessionSnapshot) -> Void)?

    init(planName: String, day: WorkoutDay, now: Date = .now) {
        snapshot = SessionSnapshot(
            sessionID: UUID(), planName: planName, day: day, startedAt: now,
            currentBlockIndex: 0, currentExerciseIndex: 0, currentRound: 1,
            phase: .exerciseReady, completedSets: []
        )
        startTimedExerciseIfNeeded(now: now)
    }

    init(snapshot: SessionSnapshot) { self.snapshot = snapshot }

    var currentBlock: ExerciseBlock? {
        guard snapshot.day.blocks.indices.contains(snapshot.currentBlockIndex) else { return nil }
        return snapshot.day.blocks[snapshot.currentBlockIndex]
    }

    var currentExercise: Exercise? {
        guard let block = currentBlock,
              block.exercises.indices.contains(snapshot.currentExerciseIndex) else { return nil }
        return block.exercises[snapshot.currentExerciseIndex]
    }

    var nextExercise: Exercise? {
        if snapshot.phase == .resting { return currentExercise }
        guard let block = currentBlock else { return nil }
        let nextIndex = snapshot.currentExerciseIndex + 1
        if block.exercises.indices.contains(nextIndex) { return block.exercises[nextIndex] }
        if snapshot.currentRound < block.rounds { return block.exercises.first }
        let nextBlockIndex = snapshot.currentBlockIndex + 1
        guard snapshot.day.blocks.indices.contains(nextBlockIndex) else { return nil }
        return snapshot.day.blocks[nextBlockIndex].exercises.first
    }

    var remainingTime: TimeInterval {
        guard let end = snapshot.timerEndDate else { return 0 }
        return max(0, end.timeIntervalSinceNow)
    }

    var currentProgression: ProgressionIntent? {
        guard let exerciseID = currentExercise?.id else { return nil }
        return snapshot.progressionByExerciseID?[exerciseID]
    }

    func setCurrentWeight(_ weight: Double) {
        guard snapshot.day.blocks.indices.contains(snapshot.currentBlockIndex),
              snapshot.day.blocks[snapshot.currentBlockIndex].exercises.indices.contains(snapshot.currentExerciseIndex) else { return }
        snapshot.day.blocks[snapshot.currentBlockIndex].exercises[snapshot.currentExerciseIndex].targetWeight = max(0, weight)
        changed()
    }

    func adjustCurrentWeight(by amount: Double) {
        setCurrentWeight((currentExercise?.targetWeight ?? 0) + amount)
    }

    func setCurrentProgression(_ progression: ProgressionIntent?) {
        guard let exerciseID = currentExercise?.id else { return }
        var selections = snapshot.progressionByExerciseID ?? [:]
        selections[exerciseID] = progression
        snapshot.progressionByExerciseID = selections
        changed()
    }

    func beginSet() {
        guard snapshot.phase == .exerciseReady else { return }
        snapshot.phase = .exerciseActive
        changed()
    }

    func completeCurrent(actualReps: Int? = nil, weight: Double? = nil, now: Date = .now) {
        guard snapshot.phase == .exerciseReady || snapshot.phase == .exerciseActive,
              let exercise = currentExercise, currentBlock != nil else { return }

        if exercise.duration != nil {
            snapshot.timerEndDate = nil
            advanceAfterExercise(now: now)
            return
        }

        snapshot.completedSets.append(CompletedSet(
            exerciseID: exercise.id, exerciseName: exercise.name,
            blockIndex: snapshot.currentBlockIndex, round: snapshot.currentRound,
            targetReps: exercise.targetReps, actualReps: actualReps ?? exercise.targetReps,
            weight: weight ?? exercise.targetWeight, completedAt: now,
            progression: currentProgression
        ))
        advanceAfterExercise(now: now)
    }

    func timerDidExpire(now: Date = .now) {
        guard snapshot.phase == .resting || currentExercise?.duration != nil else { return }
        snapshot.timerEndDate = nil
        if snapshot.phase == .resting { snapshot.phase = .exerciseReady }
        else { advanceAfterExercise(now: now) }
        changed()
    }

    func skipTimer(now: Date = .now) { timerDidExpire(now: now) }

    func addTime(_ seconds: TimeInterval, now: Date = .now) {
        guard snapshot.timerEndDate != nil else { return }
        snapshot.timerEndDate = max(snapshot.timerEndDate ?? now, now).addingTimeInterval(seconds)
        changed()
    }

    func finishEarly() {
        snapshot.phase = .completed
        snapshot.timerEndDate = nil
        changed()
    }

    func record(now: Date = .now) -> WorkoutRecord {
        WorkoutRecord(id: snapshot.sessionID, planName: snapshot.planName,
                      dayID: snapshot.day.id, dayName: snapshot.day.name,
                      startedAt: snapshot.startedAt, completedAt: now,
                      sets: snapshot.completedSets)
    }

    private func advanceAfterExercise(now: Date) {
        guard let block = currentBlock else { return }
        if snapshot.currentExerciseIndex + 1 < block.exercises.count {
            snapshot.currentExerciseIndex += 1
            snapshot.phase = .exerciseReady
            startTimedExerciseIfNeeded(now: now)
        } else if snapshot.currentRound < block.rounds {
            snapshot.currentRound += 1
            snapshot.currentExerciseIndex = 0
            let defaults = UserDefaults.standard
            let autoStartRest = defaults.object(forKey: "autoStartRestEnabled") == nil || defaults.bool(forKey: "autoStartRestEnabled")
            if block.restSeconds > 0 && autoStartRest {
                snapshot.phase = .resting
                snapshot.timerEndDate = now.addingTimeInterval(block.restSeconds)
            } else {
                snapshot.phase = .exerciseReady
                startTimedExerciseIfNeeded(now: now)
            }
        } else if snapshot.currentBlockIndex + 1 < snapshot.day.blocks.count {
            snapshot.currentBlockIndex += 1
            snapshot.currentExerciseIndex = 0
            snapshot.currentRound = 1
            snapshot.phase = .exerciseReady
            startTimedExerciseIfNeeded(now: now)
        } else {
            snapshot.phase = .completed
            snapshot.timerEndDate = nil
        }
        changed()
    }

    private func startTimedExerciseIfNeeded(now: Date) {
        guard let duration = currentExercise?.duration else { return }
        snapshot.phase = .exerciseActive
        snapshot.timerEndDate = now.addingTimeInterval(duration)
    }

    private func changed() { onChange?(snapshot) }
}
