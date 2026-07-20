import Foundation
import Observation
import WatchConnectivity
import WatchKit

@MainActor @Observable
final class WatchWorkoutModel: NSObject, WCSessionDelegate {
    var snapshot: SessionSnapshot?
    private var restHapticsEnabled = true

    override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    var currentExercise: Exercise? {
        guard let snapshot,
              snapshot.day.blocks.indices.contains(snapshot.currentBlockIndex) else { return nil }
        let block = snapshot.day.blocks[snapshot.currentBlockIndex]
        guard block.exercises.indices.contains(snapshot.currentExerciseIndex) else { return nil }
        return block.exercises[snapshot.currentExerciseIndex]
    }

    var currentBlock: ExerciseBlock? {
        guard let snapshot,
              snapshot.day.blocks.indices.contains(snapshot.currentBlockIndex) else { return nil }
        return snapshot.day.blocks[snapshot.currentBlockIndex]
    }

    var nextExercise: Exercise? {
        guard let snapshot, let block = currentBlock else { return nil }
        if snapshot.phase == .resting { return currentExercise }
        let nextIndex = snapshot.currentExerciseIndex + 1
        if block.exercises.indices.contains(nextIndex) { return block.exercises[nextIndex] }
        if snapshot.currentRound < block.rounds { return block.exercises.first }
        let nextBlockIndex = snapshot.currentBlockIndex + 1
        guard snapshot.day.blocks.indices.contains(nextBlockIndex) else { return nil }
        return snapshot.day.blocks[nextBlockIndex].exercises.first
    }

    func command(_ command: String) {
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(["command": command], replyHandler: nil)
        }
        WKInterfaceDevice.current().play(command == "complete" ? .success : .click)
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        decode(applicationContext)
    }
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) { decode(message) }

    nonisolated private func decode(_ payload: [String: Any]) {
        guard let data = payload["snapshot"] as? Data,
              let value = try? JSONDecoder().decode(SessionSnapshot.self, from: data) else { return }
        let receivedHaptics = payload["restHapticsEnabled"] as? Bool
        Task { @MainActor in
            let wasResting = snapshot?.phase == .resting
            restHapticsEnabled = receivedHaptics ?? restHapticsEnabled
            snapshot = value
            if restHapticsEnabled && wasResting && value.phase != .resting { WKInterfaceDevice.current().play(.notification) }
        }
    }
}
