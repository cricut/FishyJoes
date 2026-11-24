import ArgumentParser
@testable import FishyJoesExecute
import Foundation
import XCTest

/// Pins how `bindings/fishy-joes.yaml` is read: what each key defaults to when it's absent, and which wrong values are rejected.
/// A new key should default to today's behavior, so existing configs keep working unchanged.
class ProjectConfigTests: XCTestCase {
    static let repoRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    func read(_ yaml: String) throws -> ProjectConfig {
        let package = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
        defer { try? FileManager.default.removeItem(atPath: package) }
        try FileManager.default.createDirectory(atPath: "\(package)/bindings", withIntermediateDirectories: true)
        try yaml.write(toFile: "\(package)/bindings/fishy-joes.yaml", atomically: true, encoding: .utf8)
        return try ProjectConfig.readFromFile(basePath: package)
    }

    func assertRejected(_ yaml: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertThrowsError(try read(yaml), yaml, file: file, line: line) { error in
            XCTAssertTrue(error is ValidationError, "\(yaml)\nthrew \(error)", file: file, line: line)
        }
    }

    func describe(_ sourceryOverride: ProjectConfig.SourceryOverride?) -> String? {
        switch sourceryOverride {
        case .remote(let package): "remote \(package)"
        case .local(let path): "local \(path ?? "from PATH")"
        case nil: nil
        }
    }

    func testMinimalConfigDefaults() throws {
        let config = try read("module: Minimal")

        XCTAssertEqual(config.module, "Minimal")
        XCTAssertNil(config.publishRepository)
        XCTAssertEqual(config.requiredModules, [])
        XCTAssertEqual(config.extraDynamicLibraries, [])
        XCTAssertEqual(config.excludeSources, [])
        XCTAssertEqual(config.additionalSources, [])
        XCTAssertNil(config.ciPreCheckoutHook)
        XCTAssertNil(config.ciPreBuildHook)
        XCTAssertNil(config.ciPostBuildHook)
        XCTAssertFalse(config.ciEnableSPMCache)
        XCTAssertFalse(config.flexibleVersions)
        XCTAssertNil(config.sourceryOverride)
        XCTAssertNil(config.ciRunners)
        XCTAssertNil(config.packageRegistries)
        XCTAssertNil(config.ciDependencyAuth)
    }

    func testTestAPIConfig() throws {
        let config = try ProjectConfig.readFromFile(basePath: Self.repoRoot.appendingPathComponent("integration-tests/TestAPI").path)

        XCTAssertEqual(config.module, "TestAPI")
        XCTAssertNil(config.publishRepository)
        XCTAssertEqual(config.requiredModules, [])
        XCTAssertEqual(config.ciPreCheckoutHook, "set -euxo pipefail\n\necho \"PRE CHECKOUT hook\"\n")
        XCTAssertEqual(config.ciPreBuildHook, "set -euxo pipefail\n\necho \"PRE BUILD hook\"\n")
        XCTAssertEqual(config.ciPostBuildHook, "set -euxo pipefail\n\necho \"POST BUILD hook\"\n")
        XCTAssertTrue(config.ciEnableSPMCache)
        XCTAssertFalse(config.flexibleVersions)
        XCTAssertEqual(config.packageRegistries?.pythonIndexName, "some-hypothetical-index")
        XCTAssertNil(config.ciRunners)
        XCTAssertNil(config.ciDependencyAuth)
    }

    func testEmojiFunConfig() throws {
        let config = try ProjectConfig.readFromFile(basePath: Self.repoRoot.appendingPathComponent("Examples/EmojiFun").path)

        XCTAssertEqual(config.module, "EmojiFun")
        XCTAssertEqual(config.publishRepository, "github.com/cricut/EmojiFun")
        XCTAssertEqual(config.requiredModules, [])
        XCTAssertEqual(config.extraDynamicLibraries, [])
        XCTAssertEqual(config.excludeSources, [])
        XCTAssertFalse(config.flexibleVersions)
    }

    func testAllKeys() throws {
        let config = try read("""
            module: Widgets
            publishRepository: github.com/example/Widgets
            requiredModules: [Core, Shapes]
            extraDynamicLibraries: [libextra.so]
            excludeSources: [Internal/, Generated.swift]
            additionalSources: [Shared/Sources/, ../Other/Sources/]
            CIPreCheckoutHook: echo checkout
            CIPreBuildHook: echo build
            CIPostBuildHook: echo post
            CIEnableSPMCache: true
            flexibleVersions: true
            sourceryOverride:
              remote: krzysztofzablocki/Sourcery@2.2.5
            CIRunners:
              ubuntu: ubuntu-24.04
            CIDependencyAuth:
              user: some-user
              token: some-token
            packageRegistries:
              pythonIndexName: some-index
            """)

        XCTAssertEqual(config.module, "Widgets")
        XCTAssertEqual(config.publishRepository, "github.com/example/Widgets")
        XCTAssertEqual(config.requiredModules, ["Core", "Shapes"])
        XCTAssertEqual(config.extraDynamicLibraries, ["libextra.so"])
        XCTAssertEqual(config.excludeSources, ["Internal/", "Generated.swift"])
        XCTAssertEqual(config.additionalSources, ["Shared/Sources/", "../Other/Sources/"])
        XCTAssertEqual(config.ciPreCheckoutHook, "echo checkout")
        XCTAssertEqual(config.ciPreBuildHook, "echo build")
        XCTAssertEqual(config.ciPostBuildHook, "echo post")
        XCTAssertTrue(config.ciEnableSPMCache)
        XCTAssertTrue(config.flexibleVersions)
        XCTAssertEqual(describe(config.sourceryOverride), "remote krzysztofzablocki/Sourcery@2.2.5")
        // Runners that aren't listed keep their defaults.
        XCTAssertEqual(config.ciRunners?.macos, ProjectConfig.CIRunners.defaults.macos)
        XCTAssertEqual(config.ciRunners?.ubuntu, "ubuntu-24.04")
        XCTAssertEqual(config.ciRunners?.windows, ProjectConfig.CIRunners.defaults.windows)
        XCTAssertEqual(config.ciDependencyAuth?.user, "some-user")
        XCTAssertEqual(config.ciDependencyAuth?.token, "some-token")
        XCTAssertEqual(config.packageRegistries?.pythonIndexName, "some-index")
    }

    func testSourceryOverride() throws {
        XCTAssertEqual(describe(try read("module: M\nsourceryOverride: {local: /usr/local/bin/sourcery}").sourceryOverride), "local /usr/local/bin/sourcery")
        XCTAssertEqual(describe(try read("module: M\nsourceryOverride: {local: null}").sourceryOverride), "local from PATH")
        assertRejected("module: M\nsourceryOverride: {other: x}")
    }

    func testMissingOrInvalidFile() {
        XCTAssertThrowsError(try ProjectConfig.readFromFile(basePath: "/nonexistent-\(UUID().uuidString)")) { error in
            XCTAssertTrue(error is ValidationError, "\(error)")
        }
        assertRejected("- not\n- a\n- mapping")
        assertRejected("publishRepository: github.com/example/NoModule")
    }

    func testWrongTypesAreRejected() {
        assertRejected("module: [A, B]")
        assertRejected("module: 42")
        assertRejected("module: M\npublishRepository: [a]")
        assertRejected("module: M\nrequiredModules: Core")
        assertRejected("module: M\nrequiredModules: [1, 2]")
        assertRejected("module: M\nextraDynamicLibraries: libextra.so")
        assertRejected("module: M\nexcludeSources: Internal/")
        assertRejected("module: M\nadditionalSources: Shared/Sources/")
        assertRejected("module: M\nCIPreCheckoutHook: [echo]")
        assertRejected("module: M\nCIPreBuildHook: {run: echo}")
        assertRejected("module: M\nCIPostBuildHook: 1")
        assertRejected("module: M\nsourceryOverride: 2.2.5")
        assertRejected("module: M\nCIRunners: macos-15")
        assertRejected("module: M\nCIDependencyAuth: some-token")
        assertRejected("module: M\nCIDependencyAuth: {user: some-user}")
        assertRejected("module: M\npackageRegistries: some-index")
    }

    /// These keys fall back to their defaults instead of being rejected. Pinned so that a change is a decision.
    func testLenientKeys() throws {
        XCTAssertFalse(try read("module: M\nCIEnableSPMCache: \"yes please\"").ciEnableSPMCache)
        XCTAssertFalse(try read("module: M\nflexibleVersions: \"true\"").flexibleVersions)
        XCTAssertEqual(try read("module: M\nCIRunners: {macos: 15}").ciRunners?.macos, ProjectConfig.CIRunners.defaults.macos)
        XCTAssertNil(try read("module: M\nCIDependencyAuth: {user: 7, token: t}").ciDependencyAuth?.user)
        XCTAssertNil(try read("module: M\npackageRegistries: {pythonIndexName: [a]}").packageRegistries?.pythonIndexName)
        // Unknown keys are ignored, so a config written for a newer FishyJoes still loads.
        XCTAssertEqual(try read("module: M\nsomeFutureKey: value").module, "M")
    }
}
