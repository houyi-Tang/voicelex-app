// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "VoiceLex",
    platforms: [
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "VoiceLexCore",
            targets: ["VoiceLexCore"]
        )
    ],
    targets: [
        .target(
            name: "VoiceLexCore"
        ),
        .testTarget(
            name: "VoiceLexCoreTests",
            dependencies: ["VoiceLexCore"]
        )
    ]
)
