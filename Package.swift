// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Slippery",
    platforms: [
        .iOS(.v15),
    ],
    products: [
        .library(
            name: "Slippery",
            targets: ["Slippery"]
        ),
    ],
    targets: [
        .target(name: "Slippery"),
        .testTarget(
            name: "SlipperyTests",
            dependencies: ["Slippery"]
        ),
    ]
)
