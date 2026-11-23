// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Abra",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "AbraCore"),
        .testTarget(name: "AbraCoreTests", dependencies: ["AbraCore"]),
    ],
    swiftLanguageModes: [.v5]
)
