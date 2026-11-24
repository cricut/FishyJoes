@testable import FishyJoesExecute
import Foundation
import XCTest

/// Pins the arguments of the Sourcery run that reads the package's sources: which directories are translated.
class SourceryArgumentsTests: XCTestCase {
    func arguments(_ yaml: String, quiet: Bool = false) throws -> [String] {
        let package = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
        defer { try? FileManager.default.removeItem(atPath: package) }
        try FileManager.default.createDirectory(atPath: "\(package)/bindings", withIntermediateDirectories: true)
        try yaml.write(toFile: "\(package)/bindings/fishy-joes.yaml", atomically: true, encoding: .utf8)

        let codeGen = CodeGen()
        codeGen.config = try ProjectConfig.readFromFile(basePath: package)
        codeGen.quiet = quiet
        return codeGen.sourceryDumpArguments(templatePath: "/tmp/template.swifttemplate")
    }

    /// A package without `additionalSources` or `excludeSources` translates `Sources/` only, as it always has.
    func testSourcesOnly() throws {
        XCTAssertEqual(try arguments("module: M"), [
            "--disableCache",
            "--parseDocumentation",
            "--sources", "Sources/",
            "--templates", "/tmp/template.swifttemplate",
            "--output", ".build/sourcery-dump/",
        ])
        XCTAssertEqual(try arguments("module: M", quiet: true).first, "-q")
    }

    /// Each directory of `additionalSources` is translated too, as given: relative to the package, like `Sources/`.
    func testAdditionalSources() throws {
        let arguments = try arguments("""
            module: M
            additionalSources: [Shared/Sources/, ../Other/Sources/Other]
            """)
        XCTAssertEqual(sourcesDirectories(arguments), ["Sources/", "Shared/Sources/", "../Other/Sources/Other"])
    }

    /// `excludeSources` is resolved against `Sources/` only, also when there are additional directories.
    func testExcludeSourcesAreRelativeToSources() throws {
        let arguments = try arguments("""
            module: M
            additionalSources: [Shared/Sources/]
            excludeSources: [Internal/, Generated.swift]
            """)
        XCTAssertEqual(sourcesDirectories(arguments), ["Sources/", "Shared/Sources/"])
        XCTAssertEqual(values(of: "--exclude-sources", in: arguments), ["Sources/Internal/", "Sources/Generated.swift"])
    }

    // MARK: - Helpers

    func sourcesDirectories(_ arguments: [String]) -> [String] {
        values(of: "--sources", in: arguments)
    }

    /// The values following each occurrence of `option`.
    func values(of option: String, in arguments: [String]) -> [String] {
        zip(arguments, arguments.dropFirst()).filter { $0.0 == option }.map(\.1)
    }
}
