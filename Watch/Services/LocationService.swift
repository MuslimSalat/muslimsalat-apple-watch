import CoreLocation

/// One position when asked; the watch never follows the user in the background.
@MainActor
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var waiting: [CheckedContinuation<CLLocationCoordinate2D?, Never>] = []

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var isAuthorized: Bool { manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways }
    var isDenied: Bool { manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted }

    func current() async -> CLLocationCoordinate2D? {
        if isDenied { return nil }
        return await withCheckedContinuation { continuation in
            waiting.append(continuation)
            guard waiting.count == 1 else { return }
            if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
            else { manager.requestLocation() }
            Task { [weak self] in
                // Never leave a caller waiting for ever.
                try? await Task.sleep(for: .seconds(45))
                self?.finish(nil)
            }
        }
    }

    private func finish(_ c: CLLocationCoordinate2D?) {
        let list = waiting
        waiting = []
        list.forEach { $0.resume(returning: c) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard !self.waiting.isEmpty else { return }
            if self.isAuthorized { self.manager.requestLocation() }
            else if self.isDenied { self.finish(nil) }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let c = locations.last?.coordinate
        Task { @MainActor in self.finish(c) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finish(nil) }
    }
}
