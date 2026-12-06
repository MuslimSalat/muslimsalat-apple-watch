import Foundation

/// Where this app talks to and who it says it is. `apiKey` identifies the Apple Watch app in the admin usage pages
/// (an identification key, not a secret). Added by migration 000042 in the microservices repo; keep both equal if it is ever rotated.
public enum Config {
    public static let apiBase = URL(string: "https://muslimsalat.com")!
    public static let apiKey = "ms_watchos_14027fa2161340448d17a5eb22f0dc30"
    /// The key of this app in `/api/apps.json`.
    public static let platform = "watchos"
    public static let appGroup = "group.com.muslimsalat.app"
    public static let phoneBundleID = "com.muslimsalat.app"
    public static let privacyAddress = "muslimsalat.com/privacy"
}
