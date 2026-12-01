// swift-tools-version:5.5
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Swiftfall",
    platforms: [
        .macOS(.v10_15),
        .iOS(.v13),
        .tvOS(.v13),
        .watchOS(.v6),
    ],
    products: [
        .library(
            name: "Swiftfall",
            targets: ["Swiftfall"]),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "Swiftfall",
            dependencies: []),
        .testTarget(
            name: "SwiftfallTests",
            dependencies: ["Swiftfall"],
            path: "Tests/SwiftfallTests",
            resources: [.copy("Fixtures")]),
    ]
)
