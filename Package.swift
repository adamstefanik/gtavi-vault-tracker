// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "vault-tracker",
    defaultLocalization: "en",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "VaultTracker", targets: ["VaultTracker"]),
        .library(name: "VaultTrackerCore", targets: ["VaultTrackerCore"]),
    ],
    targets: [
        .target(name: "VaultTracker", dependencies: ["VaultTrackerCore"], resources: [.process("Resources")]),
        .target(name: "VaultTrackerCore", resources: [.process("Resources")]),
        .testTarget(name: "VaultTrackerTests", dependencies: ["VaultTracker"]),
        .testTarget(name: "VaultTrackerCoreTests", dependencies: ["VaultTrackerCore"]),
    ]
)
