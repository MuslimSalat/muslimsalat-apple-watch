import CoreLocation

@MainActor @Observable
final class CompassService: NSObject, CLLocationManagerDelegate {
    /// Degrees the watch points, from true north where a position is known.
    private(set) var heading: Double?
    /// The compass reports it cannot be trusted.
    private(set) var unsure = false
    private let manager = CLLocationManager()

    var available: Bool {
        #if DEBUG
        if DebugLaunch.heading != nil { return true }
        #endif
        return CLLocationManager.headingAvailable()
    }

    func start() {
        #if DEBUG
        if let h = DebugLaunch.heading { heading = h; return }
        #endif
        guard CLLocationManager.headingAvailable() else { return }
        manager.delegate = self
        manager.headingFilter = 1
        manager.startUpdatingHeading()
        if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways { manager.requestLocation() }
    }

    func stop() { manager.stopUpdatingHeading() }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading new: CLHeading) {
        let value = new.trueHeading >= 0 ? new.trueHeading : new.magneticHeading
        let accuracy = new.headingAccuracy
        Task { @MainActor in
            self.unsure = accuracy < 0 || accuracy > 30
            self.heading = value
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {}
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
