// swift-tools-version: 6.2
import PackageDescription
import Foundation

// Tiny module to prove FishyJoes' Rust target (spike). Point FishyJoes at this checkout with
// `swift package edit FishyJoes --path ../..`.
let package = Package(
    name: "RustProbe",
    platforms: [.macOS(.v13)],
    products: [
        .library(
            name: "RustProbe",
            type: ProcessInfo.processInfo.environment["SWIFT_PACKAGE_FORCE_DYNAMIC"] == "1" ? .dynamic : .static,
            targets: ["RustProbe"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/cricut/FishyJoes", .upToNextMajor(from: "8.2.3")),
    ],
    targets: [
        .target(name: "RustProbe"),
    ]
)
