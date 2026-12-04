// swift-tools-version:5.9
import PackageDescription

// The core logic (models, trend analysis, nudges, storage, articles) is plain
// Foundation so it can be unit-tested on any machine with `swift test`.
// The iOS app target in BurnoutGuard.xcodeproj compiles these same files.
let package = Package(
    name: "BurnoutGuardCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "BurnoutGuardCore", targets: ["BurnoutGuardCore"])
    ],
    targets: [
        .target(name: "BurnoutGuardCore", resources: [.copy("Resources/content.json"), .copy("Resources/content-nurse.json"), .copy("Resources/nurse-map-model.json"), .copy("Resources/nurse-findings.json")]),
        .testTarget(name: "BurnoutGuardCoreTests", dependencies: ["BurnoutGuardCore"])
    ]
)
