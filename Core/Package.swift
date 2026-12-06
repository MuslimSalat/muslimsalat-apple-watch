// swift-tools-version: 6.0
import PackageDescription

// Everything the watch decides (times, alerts, Ramadan, updates) lives here, away from SwiftUI, so it is tested with `swift test` and in the watch simulator.
let package = Package(
    name: "SalatCore",
    defaultLocalization: "en",
    platforms: [.watchOS(.v10), .macOS(.v14)],
    products: [.library(name: "SalatCore", targets: ["SalatCore"])],
    targets: [
        .target(name: "SalatCore"),
        .testTarget(name: "SalatCoreTests", dependencies: ["SalatCore"], resources: [.copy("Fixtures")]),
    ],
    swiftLanguageModes: [.v5]
)
