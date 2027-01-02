// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "ietf-rfc-1952",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "IETF RFC 1952", targets: ["IETF RFC 1952"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/binary", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/crc", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-1951", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "IETF RFC 1952",
            dependencies: [
                .product(name: "Product Macro", package: "product"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Byte", package: "byte"),
                .product(name: "CRC", package: "crc"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "IETF RFC 1951", package: "ietf-rfc-1951"),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
            ]
        ),
        .testTarget(
            name: "IETF RFC 1952 Tests",
            dependencies: [
                .target(name: "IETF RFC 1952"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Process", package: "process", condition: .when(platforms: [.macOS, .linux])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
