#if os(iOS)
import Foundation
import WatchConnectivity

@MainActor
final class PhoneConnectivity: NSObject, WCSessionDelegate {
    static let shared = PhoneConnectivity()
    var onCommand: ((String) -> Void)?

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ snapshot: SessionSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        let defaults = UserDefaults.standard
        let haptics = defaults.object(forKey: "restHapticsEnabled") == nil || defaults.bool(forKey: "restHapticsEnabled")
        try? WCSession.default.updateApplicationContext(["snapshot": data, "restHapticsEnabled": haptics])
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let command = message["command"] as? String else { return }
        Task { @MainActor in onCommand?(command) }
    }
}
#endif
