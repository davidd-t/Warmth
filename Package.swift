// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Warmth",
    platforms: [.macOS("27.0")],
    targets: [
        .target(name: "WarmthCore"),
        .executableTarget(
            name: "Warmth",
            dependencies: ["WarmthCore"],
            // AppKit + C display callbacks: Swift 5 mode keeps the app layer
            // free of strict-concurrency ceremony.
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(name: "WarmthCoreTests", dependencies: ["WarmthCore"]),
    ]
)
