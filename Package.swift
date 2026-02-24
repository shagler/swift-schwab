// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "SchwabAPI",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "SchwabAPI",
            targets: ["SchwabAPI"]),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "SchwabAPI",
            dependencies: []),
        .testTarget(
            name: "SchwabAPITests",
            dependencies: ["SchwabAPI"]),
    ]
)
