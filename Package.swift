// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Quadrant",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "QuadrantModel", swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(name: "QuadrantCore", dependencies: ["QuadrantModel"], swiftSettings: [.swiftLanguageMode(.v5)]),
        .executableTarget(name: "Quadrant", dependencies: ["QuadrantCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
        // The widget extension. scripts/build-app.sh wraps this executable in an .appex bundle.
        .executableTarget(
            name: "QuadrantWidget",
            dependencies: ["QuadrantModel"],
            swiftSettings: [.swiftLanguageMode(.v5), .unsafeFlags(["-application-extension"])],
            // An extension starts at NSExtensionMain, which then looks for the usual `main`.
            // `-u` keeps that symbol from being stripped now that it is no longer the entry point.
            linkerSettings: [.unsafeFlags([
                "-Xlinker", "-e", "-Xlinker", "_NSExtensionMain",
                "-Xlinker", "-u", "-Xlinker", "_main",
            ])]),
        .testTarget(name: "QuadrantCoreTests", dependencies: ["QuadrantCore", "QuadrantModel"], swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
