// swift-tools-version: 6.4
import PackageDescription

let approachableConcurrency: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "MerryCore",
    platforms: [.macOS(.v27)],
    products: [.library(name: "MerryCore", targets: ["MerryCore"])],
    targets: [
        .target(name: "MerryCore", swiftSettings: approachableConcurrency),
        .testTarget(name: "MerryCoreTests", dependencies: ["MerryCore"], swiftSettings: approachableConcurrency),
    ],
    swiftLanguageModes: [.v6]
)
