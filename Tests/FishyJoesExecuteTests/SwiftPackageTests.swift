@testable import FishyJoesExecute
import XCTest

class SwiftPackageTests: XCTestCase {
    func testSwift5_5() throws {
        let jsonURL = try XCTUnwrap(Bundle.module.url(forResource: "Resources/package-5.5", withExtension: "json"))

        let parsed = try JSONDecoder().decode(SwiftPackage.self, from: Data(contentsOf: jsonURL))

        XCTAssertEqual(parsed.dependencyMap["fishyjoes"]?.url, URL(fileURLWithPath: "/Users/acobb/src/FishyJoes"))
        XCTAssertEqual(parsed.dependencyMap["fishyjoes"]?.versionInGradleFormat(), .inline("local"))
        XCTAssertEqual(parsed.dependencyMap["crigeo"]?.url, URL(string: "https://github.com/cricut/CriGeo"))
        XCTAssertEqual(parsed.dependencyMap["crigeo"]?.versionInGradleFormat(), .inline("0.14.2"))
    }

    func testSwift5_6() throws {
        let jsonURL = try XCTUnwrap(Bundle.module.url(forResource: "Resources/package-5.6", withExtension: "json"))

        let parsed = try JSONDecoder().decode(SwiftPackage.self, from: Data(contentsOf: jsonURL))

        XCTAssertEqual(parsed.dependencyMap["fishyjoes"]?.url, URL(fileURLWithPath: "/Users/mstoker/.cricut/FishyJoes"))
        XCTAssertEqual(parsed.dependencyMap["fishyjoes"]?.versionInGradleFormat(), .inline("local"))
        XCTAssertEqual(parsed.dependencyMap["crigeo"]?.url, URL(string: "https://github.com/cricut/CriGeo"))
        XCTAssertEqual(parsed.dependencyMap["crigeo"]?.versionInGradleFormat(), .inline("fishy-joes-annotations"))
    }

    func testSwift5_8() throws {
        let jsonURL = try XCTUnwrap(Bundle.module.url(forResource: "Resources/package-5.8", withExtension: "json"))

        let parsed = try JSONDecoder().decode(SwiftPackage.self, from: Data(contentsOf: jsonURL))

        XCTAssertEqual(parsed.dependencyMap["fishyjoes"]?.url, URL(string: "https://github.com/cricut/FishyJoes"))
        XCTAssertEqual(parsed.dependencyMap["fishyjoes"]?.versionInGradleFormat(), .inline("4.0.0-alpha2"))
        XCTAssertEqual(parsed.dependencyMap["crigeo"]?.url, URL(string: "https://github.com/cricut/CriGeo"))
        XCTAssertEqual(parsed.dependencyMap["crigeo"]?.versionInGradleFormat(), .inline("2.3.0"))
    }

    func testSwift5_10() throws {
        let jsonURL = try XCTUnwrap(Bundle.module.url(forResource: "Resources/package-5.10", withExtension: "json"))

        let parsed = try JSONDecoder().decode(SwiftPackage.self, from: Data(contentsOf: jsonURL))

        XCTAssertEqual(parsed.dependencyMap["fishyjoes"]?.url, URL(string: "https://github.com/cricut/FishyJoes"))
        XCTAssertEqual(parsed.dependencyMap["fishyjoes"]?.versionInGradleFormat(), .inline("4.7.8-alpha2"))
    }

    func testPackageDotSwiftDependencyKeepsRemoteDependencyByDefault() {
        let dependency = SwiftPackage.Dependency.sourceControl(
            identity: "fishyjoes",
            location: URL(string: "https://github.com/cricut/FishyJoes")!,
            requirement: .upToNextMajor(baseVersion: SemanticVersion(major: 7))
        )

        XCTAssertEqual(
            PackageDotSwiftDependency.Dependency(from: dependency),
            .remote(
                url: "https://github.com/cricut/FishyJoes",
                .range(lowerBound: "7.0.0", upperBound: "8.0.0")
            )
        )
    }

    func testRegistryDependency() throws {
        let jsonURL = try XCTUnwrap(Bundle.module.url(forResource: "Resources/package-registry", withExtension: "json"))

        let parsed = try JSONDecoder().decode(SwiftPackage.self, from: Data(contentsOf: jsonURL))

        // Modules are looked up by name, the registry identity keeps the case of the manifest.
        XCTAssertEqual(parsed.dependencyMap["Core"]?.identity, "cricut.Core")
        XCTAssertEqual(parsed.dependencyMap["Utilities"]?.identity, "utilities")
    }

    func testRegistryDownloadPath() throws {
        let downloads = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
        defer { try? FileManager.default.removeItem(atPath: downloads) }
        func makeRelease(_ path: String) throws {
            try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
            FileManager.default.createFile(atPath: "\(path)/Package.swift", contents: Data())
        }

        // Until Swift 6.4.2.
        try makeRelease("\(downloads)/cricut/Core/0.1.5")
        XCTAssertEqual(
            SwiftPackage.registryDownloadPath(identity: "cricut.Core", version: "0.1.5", downloads: downloads),
            "\(downloads)/cricut/Core/0.1.5"
        )

        // Since Swift 6.4.2, in a directory of the registry.
        try makeRelease("\(downloads)/registry.example.com-0123abcd/cricut/Core/0.1.6")
        XCTAssertEqual(
            SwiftPackage.registryDownloadPath(identity: "cricut.Core", version: "0.1.6", downloads: downloads),
            "\(downloads)/registry.example.com-0123abcd/cricut/Core/0.1.6"
        )

        // Not downloaded.
        XCTAssertEqual(
            SwiftPackage.registryDownloadPath(identity: "cricut.Widgets", version: "0.1.0", downloads: downloads),
            "\(downloads)/cricut/Widgets/0.1.0"
        )
    }

    func testReadingSiblingsFromCheckout() throws {
        let repository = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
        defer { try? FileManager.default.removeItem(atPath: repository) }
        func makePackage(_ name: String, config: String) throws {
            try FileManager.default.createDirectory(atPath: "\(repository)/\(name)/bindings", withIntermediateDirectories: true)
            FileManager.default.createFile(atPath: "\(repository)/\(name)/bindings/fishy-joes.yaml", contents: Data(config.utf8))
        }
        try makePackage(
            "Core",
            config: """
            module: Core
            publishRepository: github.com/example/monorepo
            packagePath: Packages/Core
            tagPrefix: core/
            """
        )
        // A package in a directory that isn't published from the repository.
        try makePackage("Utilities", config: "module: Utilities\n")

        let fishyJoes = SwiftPackage.Dependency.sourceControl(
            identity: "fishyjoes",
            location: URL(string: "https://github.com/cricut/FishyJoes")!,
            requirement: .exact(version: SemanticVersion("8.3.3")!)
        )
        // The manifest in the repository refers to the packages by path.
        let package = SwiftPackage(
            dependencies: [
                .fileSystem(identity: "core", path: "\(repository)/Core"),
                .fileSystem(identity: "utilities", path: "\(repository)/Utilities"),
                fishyJoes,
            ],
            targets: []
        )
        // The published manifest refers to them by registry identity.
        let published = SwiftPackage(
            dependencies: [
                .registry(identity: "cricut.Core", requirement: .exact(version: SemanticVersion("0.4.0")!), path: nil),
                .registry(identity: "cricut.Utilities", requirement: .exact(version: SemanticVersion("1.0.0")!), path: nil),
                fishyJoes,
            ],
            targets: []
        )

        let siblings = package.readingSiblingsFromCheckout(published: published)

        // Read from the checkout, referred to as published.
        let core = try XCTUnwrap(siblings.dependencyMap["Core"])
        XCTAssertEqual(core.identity, "cricut.Core")
        XCTAssertEqual(core.localPath, "\(repository)/Core")
        XCTAssertEqual(core.versionInGradleFormat(flexibleVersions: true), .rich(["strictly(\"0.4.0\")"]))
        XCTAssertEqual(core.tagPatternAndVersionConstraint()?.tagPattern, "core/{{version}}-dart-publish")
        XCTAssertEqual(PackageDotSwiftDependency.Dependency(from: core), .local(path: "\(repository)/Core"))

        // Without a packagePath, the dependency stays a directory.
        let utilities = try XCTUnwrap(siblings.dependencyMap["Utilities"])
        XCTAssertEqual(utilities.identity, "utilities")
        XCTAssertEqual(utilities.versionInGradleFormat(), .inline("local"))

        XCTAssertEqual(siblings.dependencyMap["FishyJoes"]?.identity, "fishyjoes")
    }

    func testPublishedManifestEnvironment() throws {
        let package = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
        defer { try? FileManager.default.removeItem(atPath: package) }
        try FileManager.default.createDirectory(atPath: "\(package)/bindings", withIntermediateDirectories: true)
        FileManager.default.createFile(
            atPath: "\(package)/bindings/fishy-joes.yaml",
            contents: Data("module: Widgets\npublishedManifestEnvironment:\n  USE_REGISTRY: 1\n".utf8)
        )
        XCTAssertEqual(try ProjectConfig.readFromFile(basePath: package).publishedManifestEnvironment, ["USE_REGISTRY": "1"])

        FileManager.default.createFile(atPath: "\(package)/bindings/fishy-joes.yaml", contents: Data("module: Widgets\n".utf8))
        XCTAssertEqual(try ProjectConfig.readFromFile(basePath: package).publishedManifestEnvironment, [:])
    }
}
