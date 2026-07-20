import XCTest
@testable import LiftState

@MainActor
final class WorkoutSessionTests: XCTestCase {
    func testSupersetRestsOnlyAfterFullRound() {
        let day = WorkoutPlan.sample.days[0]
        let session = WorkoutSession(planName: "Test", day: day, now: Date(timeIntervalSince1970: 1_000))

        XCTAssertEqual(session.currentExercise?.name, "Bench Press")
        session.completeCurrent(now: Date(timeIntervalSince1970: 1_010))
        XCTAssertEqual(session.currentExercise?.name, "Cable Row")
        XCTAssertEqual(session.snapshot.phase, .exerciseReady)

        session.completeCurrent(now: Date(timeIntervalSince1970: 1_020))
        XCTAssertEqual(session.snapshot.phase, .resting)
        XCTAssertEqual(session.snapshot.timerEndDate, Date(timeIntervalSince1970: 1_080))
        XCTAssertEqual(session.snapshot.currentRound, 2)
        XCTAssertEqual(session.currentExercise?.name, "Bench Press")
        XCTAssertEqual(session.nextExercise?.name, "Bench Press")
    }

    func testRestExpiryRevealsNextExercise() {
        let session = WorkoutSession(planName: "Test", day: WorkoutPlan.sample.days[0])
        session.completeCurrent()
        session.completeCurrent()
        session.timerDidExpire()
        XCTAssertEqual(session.snapshot.phase, .exerciseReady)
        XCTAssertEqual(session.currentExercise?.name, "Bench Press")
    }

    func testAbsoluteTimerAddTime() {
        let start = Date(timeIntervalSince1970: 2_000)
        let session = WorkoutSession(planName: "Test", day: WorkoutPlan.sample.days[0], now: start)
        session.completeCurrent(now: start)
        session.completeCurrent(now: start)
        session.addTime(30, now: start)
        XCTAssertEqual(session.snapshot.timerEndDate, start.addingTimeInterval(90))
    }

    func testTimedStretchStartsTimerRegardlessOfBlockType() {
        let start = Date(timeIntervalSince1970: 3_000)
        let stretch = Exercise(name: "Weighted Stretch", targetReps: 0, targetWeight: 25, duration: 45)
        let day = WorkoutDay(name: "Mobility", blocks: [
            ExerciseBlock(kind: .straightSets, exercises: [stretch], rounds: 1, restSeconds: 0)
        ])
        let session = WorkoutSession(planName: "Test", day: day, now: start)

        XCTAssertEqual(session.snapshot.phase, .exerciseActive)
        XCTAssertEqual(session.snapshot.timerEndDate, start.addingTimeInterval(45))
        session.timerDidExpire(now: start.addingTimeInterval(45))
        XCTAssertEqual(session.snapshot.phase, .completed)
    }

    func testWorkoutHistoryPreservesSessionAndSetDates() {
        let startedAt = Date(timeIntervalSince1970: 4_000)
        let setCompletedAt = Date(timeIntervalSince1970: 4_030)
        let workoutCompletedAt = Date(timeIntervalSince1970: 4_100)
        let session = WorkoutSession(planName: "Test", day: WorkoutPlan.sample.days[1], now: startedAt)

        session.completeCurrent(now: setCompletedAt)
        let record = session.record(now: workoutCompletedAt)

        XCTAssertEqual(record.startedAt, startedAt)
        XCTAssertEqual(record.completedAt, workoutCompletedAt)
        XCTAssertEqual(record.sets.first?.completedAt, setCompletedAt)
    }

    func testInWorkoutWeightAdjustmentIsLogged() {
        let session = WorkoutSession(planName: "Test", day: WorkoutPlan.sample.days[1])

        session.setCurrentWeight(237.5)
        XCTAssertEqual(session.currentExercise?.targetWeight, 237.5)
        session.completeCurrent()

        XCTAssertEqual(session.snapshot.completedSets.first?.weight, 237.5)
    }

    func testProgressionIntentIsStoredWithCompletedSet() {
        let session = WorkoutSession(planName: "Test", day: WorkoutPlan.sample.days[1])

        session.setCurrentProgression(.increase)
        session.completeCurrent()

        XCTAssertEqual(session.snapshot.completedSets.first?.progression, .increase)
    }

    func testHistoryCSVIncludesDatesProgressionAndEscapesText() {
        let session = WorkoutSession(planName: "Plan, A", day: WorkoutPlan.sample.days[1])
        session.setCurrentProgression(.increase)
        session.completeCurrent()
        let document = WorkoutHistoryCSVDocument(workouts: [session.record()])

        XCTAssertTrue(document.csv.contains("\"Plan, A\""))
        XCTAssertTrue(document.csv.contains("\"increase\""))
        XCTAssertTrue(document.csv.contains("\"workout_completed_at\""))
        XCTAssertTrue(document.csv.contains("\"set_completed_at\""))
    }
}
