// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DNSFlip",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "DNSFlip",
            path: "Sources/DNSFlip",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
