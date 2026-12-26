// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WindowSnap",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "SnapCore"),
        .executableTarget(name: "WindowSnap", dependencies: ["SnapCore"]),
        .testTarget(name: "SnapCoreTests", dependencies: ["SnapCore"]),
    ]
)
