// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GoatKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "GoatProtocol", targets: ["GoatProtocol"]),
        .library(name: "GoatCrypto", targets: ["GoatCrypto"]),
        .library(name: "GoatKeychain", targets: ["GoatKeychain"]),
        .library(name: "GoatTransport", targets: ["GoatTransport"]),
        .library(name: "GoatSession", targets: ["GoatSession"]),
        .library(name: "GoatDesign", targets: ["GoatDesign"]),
        .library(name: "FeatureKit", targets: ["FeatureKit"]),
        .library(name: "CodeFeature", targets: ["CodeFeature"]),
        .library(name: "SettingsFeature", targets: ["SettingsFeature"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-certificates.git", from: "1.0.0"),
    ],
    targets: [
        .target(name: "GoatProtocol"),
        .target(
            name: "GoatCrypto",
            dependencies: [
                .product(name: "X509", package: "swift-certificates"),
            ]
        ),
        .target(name: "GoatKeychain", dependencies: ["GoatCrypto"]),
        .target(
            name: "GoatTransport",
            dependencies: ["GoatProtocol", "GoatCrypto", "GoatKeychain"]
        ),
        .target(name: "GoatSession", dependencies: ["GoatProtocol", "GoatTransport", "GoatKeychain"]),
        .target(name: "GoatDesign"),
        .target(name: "FeatureKit", dependencies: ["GoatDesign"]),
        .target(
            name: "CodeFeature",
            dependencies: ["FeatureKit", "GoatSession", "GoatDesign", "GoatTransport", "GoatKeychain"]
        ),
        .target(
            name: "SettingsFeature",
            dependencies: ["FeatureKit", "GoatSession", "GoatDesign", "GoatKeychain"]
        ),
        .testTarget(name: "GoatProtocolTests", dependencies: ["GoatProtocol"]),
        .testTarget(name: "GoatCryptoTests", dependencies: ["GoatCrypto"]),
        .testTarget(name: "GoatSessionTests", dependencies: ["GoatSession"]),
    ]
)
