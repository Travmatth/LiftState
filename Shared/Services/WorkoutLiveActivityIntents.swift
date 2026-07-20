import AppIntents
import Foundation

extension Notification.Name {
    static let workoutLiveActivityCommand = Notification.Name("LiftState.workoutLiveActivityCommand")
}

private func sendWorkoutCommand(_ command: String, sessionID: String) {
    NotificationCenter.default.post(
        name: .workoutLiveActivityCommand,
        object: nil,
        userInfo: ["command": command, "sessionID": sessionID]
    )
}

struct CompleteSetIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Complete Set"
    static let description = IntentDescription("Completes the current set and advances the active workout.")

    @Parameter(title: "Session ID") var sessionID: String

    init() { sessionID = "" }
    init(sessionID: UUID) { self.sessionID = sessionID.uuidString }

    func perform() async throws -> some IntentResult {
        sendWorkoutCommand("complete", sessionID: sessionID)
        return .result()
    }
}

struct SkipRestIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Skip Rest"

    @Parameter(title: "Session ID") var sessionID: String

    init() { sessionID = "" }
    init(sessionID: UUID) { self.sessionID = sessionID.uuidString }

    func perform() async throws -> some IntentResult {
        sendWorkoutCommand("skip", sessionID: sessionID)
        return .result()
    }
}

struct AddRestTimeIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Add 30 Seconds"

    @Parameter(title: "Session ID") var sessionID: String

    init() { sessionID = "" }
    init(sessionID: UUID) { self.sessionID = sessionID.uuidString }

    func perform() async throws -> some IntentResult {
        sendWorkoutCommand("add30", sessionID: sessionID)
        return .result()
    }
}
