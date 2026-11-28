// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TouchTrap",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "TouchTrap", path: "Sources/TouchTrap")
    ],
    swiftLanguageModes: [.v5]
)
