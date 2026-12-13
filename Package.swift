// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LKey",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "LKeyEngine", targets: ["LKeyEngine"]),
        .executable(name: "LKey", targets: ["LKey"]),
    ],
    targets: [
        .target(name: "LKeyEngine"),
        .executableTarget(name: "LKey", dependencies: ["LKeyEngine"]),
        .testTarget(name: "LKeyEngineTests", dependencies: ["LKeyEngine"]),
    ]
)
