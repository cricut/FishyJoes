// swift-tools-version:6.0

import PackageDescription
import Foundation

let forceDynamic = ProcessInfo.processInfo.environment["SWIFT_PACKAGE_FORCE_DYNAMIC"] == "1"

let package = Package(
    name: "Shapes",
    platforms: [.macOS(.v13), .iOS(.v15)],
    products: [
        .library(
            name: "Shapes",
            type: forceDynamic ? .dynamic : nil,
            targets: ["Shapes"]
        ),
    ],
    dependencies: [
        ProcessInfo.processInfo.environment["FISHYJOES"] == "1" ? .package(name: "FishyJoes", path: "../../../..") : nil,
    ].compactMap { $0 },
    targets: [
        .target(name: "Shapes"),
    ],
    swiftLanguageModes: [.v5]
)
