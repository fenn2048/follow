// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "FollowReader",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "FollowReader",
            targets: ["FollowReader"]
        )
    ],
    dependencies: [
        // Readium Swift Toolkit for EPUB parsing
        .package(url: "https://github.com/readium/swift-toolkit.git", from: "2.5.0")
    ],
    targets: [
        .target(
            name: "FollowReader",
            dependencies: [
                .product(name: "ReadiumStreamer", package: "swift-toolkit"),
                .product(name: "ReadiumOPDS", package: "swift-toolkit")
            ],
            path: "FollowReader"
        ),
        .testTarget(
            name: "FollowReaderTests",
            dependencies: ["FollowReader"],
            path: "Tests"
        )
    ]
)
