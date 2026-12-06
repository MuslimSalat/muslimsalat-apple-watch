import WatchConnectivity
import SalatCore

/// Takes the place and settings from the iPhone app when there is one. The watch never depends on it.
final class PhoneLink: NSObject, WCSessionDelegate {
    static let shared = PhoneLink()

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    private func take(_ context: [String: Any]) {
        guard let phone = PhoneSettings.decode(context) else { return }
        Task { @MainActor in AppModel.shared.receive(phone) }
    }

    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        take(session.receivedApplicationContext)
    }

    func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) { take(context) }
}
