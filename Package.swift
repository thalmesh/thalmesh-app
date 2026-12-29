// swift-tools-version:6.0
import PackageDescription

// The app's libraries. ThalmeshAppCore holds the models, the stores and the port to a host (`HostLink`); the
// screens and the Thalmesh adapter build on it. The iOS and macOS apps are thin shells over these.
let package = Package(
    name: "ThalmeshApp",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "ThalmeshAppCore", targets: ["ThalmeshAppCore"]),
        .library(name: "ThalmeshAppUI", targets: ["ThalmeshAppUI"]),
    ],
    targets: [
        .target(name: "ThalmeshAppCore"),
        .target(name: "ThalmeshAppUI", dependencies: ["ThalmeshAppCore"]),
        .testTarget(name: "ThalmeshAppCoreTests", dependencies: ["ThalmeshAppCore"]),
        .testTarget(name: "ThalmeshAppUITests", dependencies: ["ThalmeshAppUI", "ThalmeshAppCore"]),
    ]
)
