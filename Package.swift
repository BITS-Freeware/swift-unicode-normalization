// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "UnicodeNormalization",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [.library(name: "UnicodeNormalization", targets: ["UnicodeNormalization"])],
    targets: [
        .target(name: "UnicodeNormalization"),
        .executableTarget(name: "Bench", dependencies: ["UnicodeNormalization"]),
        .testTarget(name: "UnicodeNormalizationTests", dependencies: ["UnicodeNormalization"]),
        .testTarget(name: "ConformanceTests", dependencies: ["UnicodeNormalization"])
    ]
)
