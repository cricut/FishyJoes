@testable import FishyJoesExecute
import Foundation
import XCTest
import Yams

/// Guards the CI workflows that `fishy-joes generate` installs for a single-package repository.
///
/// The templates are rendered the way `CodeGen` renders them (same `FileTemplater`, same generation phases),
/// but without Sourcery or `swift package dump-package`, so these tests run in `swift test` on any OS.
class RootWorkflowTests: XCTestCase {
    static let repoRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    static let templateRoot = repoRoot.appendingPathComponent("Sources/FishyJoesExecute/Resources/bindings-template")
    static let testAPI = repoRoot.appendingPathComponent("integration-tests/TestAPI")

    /// What `swift package dump-package` reports for a package that depends on a local FishyJoes checkout,
    /// as TestAPI does when `FISHYJOES=1`. Of the generation phases' replacements, the workflow templates only use
    /// `__PYTHON_PUBLISH_INDEX_FLAG__`, which comes from the config, so this doesn't need to be more complete.
    static var packageInfo: SwiftPackage {
        get throws {
            let json = """
            {
              "dependencies": [{"fileSystem": [{"identity": "fishyjoes", "path": "\(repoRoot.path)"}]}],
              "targets": [{"name": "Module"}]
            }
            """
            return try JSONDecoder().decode(SwiftPackage.self, from: Data(json.utf8))
        }
    }

    /// Renders `bindings-template/workflows` into a dictionary of file name to contents, for the package at `basePath`.
    func renderWorkflows(basePath: String) throws -> [String: String] {
        let config = try ProjectConfig.readFromFile(basePath: basePath)
        let codeGen = CodeGen()
        codeGen.config = config
        codeGen.packageInfo = try Self.packageInfo
        codeGen.dependencyConfigs = [config.module: config]
        let templater = try FileTemplater(
            config: config,
            phasesList: codeGen.generationPhases,
            swiftPackage: codeGen.packageInfo,
            includeFilesNotMarkedAsGenerated: false
        )

        let output = temporaryDirectory()
        defer { try? FileManager.default.removeItem(atPath: output) }
        try templater.install("./workflows", in: Self.templateRoot.path, to: output)
        return try contentsOfFiles(in: output)
    }

    func testRootWorkflowsMatchTestAPI() throws {
        let rendered = try renderWorkflows(basePath: Self.testAPI.path)
        let committed = try contentsOfFiles(in: Self.testAPI.appendingPathComponent("bindings/workflows").path)

        XCTAssertEqual(
            rendered.keys.sorted(), committed.keys.sorted(),
            "The set of workflows changed. Regenerate integration-tests/TestAPI and commit the result."
        )
        for (name, workflow) in rendered.sorted(by: { $0.key < $1.key }) {
            guard let expected = committed[name] else { continue }
            assertSameLines(
                workflow, expected,
                "\(name) no longer matches integration-tests/TestAPI/bindings/workflows/\(name). "
                    + "If the change is intended, regenerate TestAPI and commit the result, so the diff shows what every single-package repository gets."
            )
        }
    }

    /// `fishy-joes generate` copies `bindings/workflows/GENERATED-*.yaml` to `.github/workflows`.
    func testTestAPIInstalledWorkflowsMatchBindings() throws {
        let bindings = try contentsOfFiles(in: Self.testAPI.appendingPathComponent("bindings/workflows").path)
        let installed = try contentsOfFiles(in: Self.testAPI.appendingPathComponent(".github/workflows").path)
            .filter { $0.key.hasPrefix("GENERATED-") }
        XCTAssertEqual(installed, bindings)
    }

    func testTestAPIWorkflowsAreValidRootWorkflows() throws {
        let rendered = try renderWorkflows(basePath: Self.testAPI.path)
        for (file, workflow) in rendered {
            try assertValidRootWorkflow(workflow, "testapi/\(file)")
        }
    }

    // MARK: - Helpers

    /// Checks that hold for every workflow installed in a single-package repository.
    func assertValidRootWorkflow(_ workflow: String, _ name: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let leftover = workflow.range(of: "__[A-Z][A-Z0-9_]*__", options: .regularExpression).map { String(workflow[$0]) }
        XCTAssertNil(leftover, "\(name) has an unreplaced placeholder", file: file, line: line)

        let parsed = try Yams.load(yaml: workflow) as? [String: Any]
        XCTAssertNotNil(parsed, "\(name) isn't a YAML mapping", file: file, line: line)
        XCTAssertNotNil(parsed?["jobs"], "\(name) has no jobs", file: file, line: line)

        // A root workflow is triggered by events, never called by another workflow, so `inputs` is always empty there.
        // An expression that reads it would only work by accident.
        XCTAssertFalse(workflow.contains("inputs."), "\(name) refers to workflow inputs", file: file, line: line)
        XCTAssertFalse(workflow.contains("workflow_call"), "\(name) is a called workflow", file: file, line: line)
    }

    /// Like `XCTAssertEqual`, but reports the first line that differs instead of two copies of a long file.
    func assertSameLines(_ actual: String, _ expected: String, _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        guard actual != expected else { return }
        let actualLines = actual.components(separatedBy: "\n")
        let expectedLines = expected.components(separatedBy: "\n")
        let index = zip(actualLines, expectedLines).enumerated().first { $0.element.0 != $0.element.1 }?.offset ?? min(actualLines.count, expectedLines.count)
        let rendered = index < actualLines.count ? actualLines[index] : "<end of file>"
        let committed = index < expectedLines.count ? expectedLines[index] : "<end of file>"
        XCTFail("\(message)\nFirst difference at line \(index + 1):\n  rendered:  \(rendered)\n  committed: \(committed)", file: file, line: line)
    }

    func contentsOfFiles(in directory: String) throws -> [String: String] {
        var result: [String: String] = [:]
        for name in try FileManager.default.contentsOfDirectory(atPath: directory) {
            result[name] = try String(contentsOfFile: "\(directory)/\(name)", encoding: .utf8)
        }
        return result
    }

    func temporaryDirectory() -> String {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
    }
}
