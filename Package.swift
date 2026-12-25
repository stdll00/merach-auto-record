// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MerachAutoRecord",
    platforms: [
        .iOS(.v16),
        .macOS(.v13),
    ],
    products: [
        .library(name: "MerachAutoRecord", targets: ["MerachAutoRecord"]),
    ],
    targets: [
        .target(
            name: "MerachAutoRecord",
            path: "Sources/MerachAutoRecord"
        ),
        .testTarget(
            name: "MerachAutoRecordTests",
            dependencies: ["MerachAutoRecord"],
            path: "Tests/MerachAutoRecordTests"
        ),
    ]
)
