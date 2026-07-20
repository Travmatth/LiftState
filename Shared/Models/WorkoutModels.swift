import Foundation

enum WorkoutPhase: String, Codable, Sendable {
    case exerciseReady
    case exerciseActive
    case resting
    case completed
}

enum ProgressionIntent: String, Codable, CaseIterable, Identifiable, Sendable {
    case decrease, maintain, increase

    var id: Self { self }
    var title: String {
        switch self {
        case .decrease: "Go down"
        case .maintain: "Stay"
        case .increase: "Go up"
        }
    }
    var shortTitle: String {
        switch self {
        case .decrease: "Down"
        case .maintain: "Stay"
        case .increase: "Up"
        }
    }
    var systemImage: String {
        switch self {
        case .decrease: "arrow.down"
        case .maintain: "equal"
        case .increase: "arrow.up"
        }
    }
}

enum BlockKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case straightSets
    case superset
    case timed

    var id: Self { self }
    var title: String {
        switch self {
        case .straightSets: "Straight Sets"
        case .superset: "Superset"
        case .timed: "Timed"
        }
    }
}

struct Exercise: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var targetReps: Int
    var targetWeight: Double
    var duration: TimeInterval?
    var isPerSide = false
    var notes = ""

    var prescription: String {
        if let duration {
            let hold = "\(Int(duration)) sec" + (isPerSide ? " / side" : "")
            guard targetWeight > 0 else { return hold }
            let weight = targetWeight.formatted(.number.precision(.fractionLength(0...1)))
            return "\(weight) lb · \(hold)"
        }
        let reps = "\(targetReps)" + (isPerSide ? " / side" : "")
        return "\(targetWeight.formatted(.number.precision(.fractionLength(0...1)))) lb × \(reps)"
    }
}

struct ExerciseBlock: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var kind: BlockKind
    var exercises: [Exercise]
    var rounds: Int
    var restSeconds: TimeInterval

    var displayName: String { kind.title }
}

struct WorkoutDay: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var blocks: [ExerciseBlock]
}

struct WorkoutPlan: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var days: [WorkoutDay]
    var updatedAt = Date()
}

struct CompletedSet: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var exerciseID: UUID
    var exerciseName: String
    var blockIndex: Int
    var round: Int
    var targetReps: Int
    var actualReps: Int
    var weight: Double
    var completedAt = Date()
    var rpe: Double?
    var note: String?
    var progression: ProgressionIntent?
}

struct WorkoutRecord: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var planName: String
    var dayID: UUID
    var dayName: String
    var startedAt: Date
    var completedAt: Date
    var sets: [CompletedSet]

    var duration: TimeInterval { completedAt.timeIntervalSince(startedAt) }
    var volume: Double { sets.reduce(0) { $0 + $1.weight * Double($1.actualReps) } }
}

extension WorkoutPlan {
    static let sample = WorkoutPlan(
        name: "My 3-Day Split",
        days: [
            WorkoutDay(name: "Day 1 — Push", blocks: [
                ExerciseBlock(kind: .superset, exercises: [
                    Exercise(name: "Bench Press", targetReps: 8, targetWeight: 185),
                    Exercise(name: "Cable Row", targetReps: 10, targetWeight: 140)
                ], rounds: 3, restSeconds: 60),
                ExerciseBlock(kind: .straightSets, exercises: [
                    Exercise(name: "Overhead Press", targetReps: 8, targetWeight: 95)
                ], rounds: 3, restSeconds: 90),
                ExerciseBlock(kind: .timed, exercises: [
                    Exercise(name: "Doorway Pec Stretch", targetReps: 0, targetWeight: 0, duration: 45, isPerSide: true)
                ], rounds: 2, restSeconds: 0)
            ]),
            WorkoutDay(name: "Day 2 — Pull", blocks: [
                ExerciseBlock(kind: .straightSets, exercises: [
                    Exercise(name: "Deadlift", targetReps: 5, targetWeight: 225),
                ], rounds: 3, restSeconds: 120)
            ]),
            WorkoutDay(name: "Day 3 — Legs", blocks: [
                ExerciseBlock(kind: .straightSets, exercises: [
                    Exercise(name: "Back Squat", targetReps: 8, targetWeight: 185),
                ], rounds: 3, restSeconds: 120)
            ])
        ]
    )
}
