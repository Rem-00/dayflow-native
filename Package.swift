// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "DayFlow",
    platforms: [
        .iOS(.v18),
    ],
    products: [
        .library(
            name: "DayFlow",
            targets: ["DayFlow"]
        ),
    ],
    targets: [
        .target(
            name: "DayFlow"
        ),
    ],
    swiftLanguageModes: [.v5]
)
