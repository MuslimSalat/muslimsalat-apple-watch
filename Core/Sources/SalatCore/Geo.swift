import Foundation

public enum Geo {
    public static let kaaba = (latitude: 21.4225, longitude: 39.8262)

    static func rad(_ d: Double) -> Double { d * .pi / 180 }

    public static func distanceKm(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Double {
        let dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1)
        let h = pow(sin(dLat / 2), 2) + cos(rad(lat1)) * cos(rad(lat2)) * pow(sin(dLon / 2), 2)
        return 2 * 6371.0088 * asin(min(1, sqrt(h)))
    }

    public static func distanceToKaabaKm(_ lat: Double, _ lon: Double) -> Double { distanceKm(lat, lon, kaaba.latitude, kaaba.longitude) }

    /// Degrees from true north on the great circle to the Kaaba.
    public static func bearingToKaaba(_ lat: Double, _ lon: Double) -> Double {
        let dLon = rad(kaaba.longitude - lon)
        let y = sin(dLon) * cos(rad(kaaba.latitude))
        let x = cos(rad(lat)) * sin(rad(kaaba.latitude)) - sin(rad(lat)) * cos(rad(kaaba.latitude)) * cos(dLon)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }

    /// How far to turn to face the Qibla: positive = to the right, in -180...180.
    public static func turn(heading: Double, qibla: Double) -> Double {
        var d = (qibla - heading).truncatingRemainder(dividingBy: 360)
        if d > 180 { d -= 360 }
        if d < -180 { d += 360 }
        return d
    }
    /// "Facing the Qibla" within this many degrees.
    public static let facingDegrees = 3.0

    /// "lat,lng" to 4 decimals, as the server is sent a position.
    public static func placeText(_ lat: Double, _ lon: Double) -> String {
        String(format: "%.4f,%.4f", locale: Locale(identifier: "en_US_POSIX"), lat, lon)
    }

    public static func coordinates(_ placeText: String) -> (Double, Double)? {
        let p = placeText.split(separator: ",").map { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard p.count == 2, let a = p[0], let b = p[1] else { return nil }
        return (a, b)
    }

    /// Far enough that the local mosque may be another one: take the new position.
    public static let refetchKm = 5.0
    /// Far enough to ask the server whether this is another city.
    public static let cityCheckKm = 1.0

    public enum Move: Equatable { case stay, checkCity, adopt }

    public static func move(from old: String?, to new: String) -> Move {
        guard let old, let a = coordinates(old), let b = coordinates(new) else { return .adopt }
        let km = distanceKm(a.0, a.1, b.0, b.1)
        if km > refetchKm { return .adopt }
        return km > cityCheckKm ? .checkCity : .stay
    }
}
