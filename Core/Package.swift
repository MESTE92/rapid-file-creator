// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RapidFileCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "RapidFileCore", targets: ["RapidFileCore"])
    ],
    targets: [
        .target(name: "RapidFileCore"),
        .testTarget(name: "RapidFileCoreTests", dependencies: ["RapidFileCore"]),
    ],
    swiftLanguageModes: [.v6]
)
