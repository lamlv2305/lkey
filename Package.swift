// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LKey",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "LKeyEngine", targets: ["LKeyEngine"]),
        .executable(name: "LKey", targets: ["LKey"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.1"),
    ],
    targets: [
        .target(name: "LKeyEngine"),
        .executableTarget(
            name: "LKey",
            dependencies: ["LKeyEngine", .product(name: "Sparkle", package: "Sparkle")],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .testTarget(name: "LKeyEngineTests", dependencies: ["LKeyEngine"]),
    ]
)
