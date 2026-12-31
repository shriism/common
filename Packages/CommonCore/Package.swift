// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CommonCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "CommonCore", targets: ["CommonCore"])],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift", from: "7.0.0"),
        .package(url: "https://github.com/open-spaced-repetition/swift-fsrs", from: "6.0.0"),
    ],
    targets: [
        .target(name: "CommonCore", dependencies: [
            .product(name: "GRDB", package: "GRDB.swift"),
            .product(name: "FSRS", package: "swift-fsrs"),
        ]),
        .testTarget(name: "CommonCoreTests", dependencies: ["CommonCore"]),
    ]
)
