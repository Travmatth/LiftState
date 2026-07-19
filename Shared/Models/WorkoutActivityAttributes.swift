import ActivityKit
import Foundation

struct WorkoutActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var phase: WorkoutPhase
        var exerciseName: String
        var setNumber: Int
        var totalSets: Int
        var prescription: String
        var nextName: String?
        var nextPrescription: String?
        var timerEndDate: Date?
    }

    var sessionID: UUID
    var dayName: String
}

