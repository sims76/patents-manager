// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "InventionsManager",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "InventionsManager",
            path: "Sources",
            swiftSettings: [.unsafeFlags(["-parse-as-library"])]
        )
    ]
)