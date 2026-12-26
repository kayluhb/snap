// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Snap",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "SnapCore"),
        .executableTarget(name: "Snap", dependencies: ["SnapCore"]),
        .testTarget(name: "SnapCoreTests", dependencies: ["SnapCore"]),
    ]
)
