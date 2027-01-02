// swift-tools-version:6.0
import PackageDescription

// The app's libraries. ThalmeshAppCore holds the models, the stores and the port to a host (`HostLink`); the
// screens and the Thalmesh adapter build on it. ThalmeshAppMesh is the device side of pairing over the Thalmesh
// libraries, behind Core's `PairingService`. The iOS and macOS apps are thin shells over these.
let package = Package(
    name: "ThalmeshApp",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "ThalmeshAppCore", targets: ["ThalmeshAppCore"]),
        .library(name: "ThalmeshAppUI", targets: ["ThalmeshAppUI"]),
        .library(name: "ThalmeshAppMesh", targets: ["ThalmeshAppMesh"]),
    ],
    dependencies: [
        // Pinned by revision: the Thalmesh libraries have no release yet.
        .package(url: "https://github.com/thalmesh/thalmesh.git", revision: "5330cae063e42fdc72c58b33e9895e36612672f0"),
        // Both already dependencies of the package above, at these pins; named here because the app makes its own
        // NATS user nkey and reads the pairing messages. Keep the messaging revision equal to thalmesh's.
        .package(url: "https://github.com/thalmesh/thalmesh-messaging.git", revision: "1025c7b7f91d00a43e4b3669e526f4ab698e3b98"),
        .package(url: "https://github.com/nats-io/nkeys.swift.git", .upToNextMinor(from: "0.2.0")),
    ],
    targets: [
        .target(name: "ThalmeshAppCore"),
        .target(name: "ThalmeshAppUI", dependencies: ["ThalmeshAppCore"]),
        .target(
            name: "ThalmeshAppMesh",
            dependencies: [
                "ThalmeshAppCore",
                .product(name: "ThalmeshIdentity", package: "thalmesh"),
                .product(name: "ThalmeshClient", package: "thalmesh"),
                .product(name: "ThalmeshMessaging", package: "thalmesh-messaging"),
                .product(name: "NKeys", package: "nkeys.swift"),
            ]),
        .testTarget(name: "ThalmeshAppCoreTests", dependencies: ["ThalmeshAppCore"]),
        .testTarget(name: "ThalmeshAppUITests", dependencies: ["ThalmeshAppUI", "ThalmeshAppCore"]),
        .testTarget(
            name: "ThalmeshAppMeshTests",
            dependencies: [
                "ThalmeshAppMesh",
                .product(name: "ThalmeshIdentity", package: "thalmesh"),
                .product(name: "ThalmeshClient", package: "thalmesh"),
                .product(name: "ThalmeshMessaging", package: "thalmesh-messaging"),
                .product(name: "NKeys", package: "nkeys.swift"),
            ]),
    ]
)
