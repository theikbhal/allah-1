// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "StreakApp",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "StreakApp", path: "Sources/StreakApp")
    ]
)
