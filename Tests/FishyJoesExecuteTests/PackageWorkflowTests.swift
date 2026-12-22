@testable import FishyJoesExecute
import Foundation
import XCTest

/// Guards the CI workflows that `fishy-joes generate` installs for a package in a subdirectory of a repository publishing
/// several packages, using the `integration-tests/Monorepo` fixture: that directory stands for the repository root.
class PackageWorkflowTests: XCTestCase {
    static let monorepo = WorkflowRendering.repoRoot.appendingPathComponent("integration-tests/Monorepo")
    static let shapes = monorepo.appendingPathComponent("Packages/Shapes")

    func testPackageWorkflowsMatchMonorepoFixture() throws {
        try assertRenderedWorkflowsMatchCommitted(
            package: Self.shapes,
            "If the change is intended, regenerate integration-tests/Monorepo/Packages/Shapes and commit the result."
        )
    }

    /// A package's workflows are installed at the repository root, where GitHub looks for them, prefixed with its module
    /// name so that the packages don't overwrite each other's.
    func testPackageWorkflowsAreInstalledAtRepositoryRoot() throws {
        let bindings = try WorkflowRendering.contentsOfFiles(in: Self.shapes.appendingPathComponent("bindings/workflows").path)
        let installed = try WorkflowRendering.contentsOfFiles(in: Self.monorepo.appendingPathComponent(".github/workflows").path)
            .filter { $0.key.hasPrefix("Shapes-GENERATED-") }
        XCTAssertEqual(installed, Dictionary(uniqueKeysWithValues: bindings.map { ("Shapes-\($0.key)", $0.value) }))
        XCTAssertFalse(FileManager.default.fileExists(atPath: Self.shapes.appendingPathComponent(".github").path))
    }

    func testShapesWorkflowsArePackageWorkflows() throws {
        let rendered = try WorkflowRendering.renderWorkflows(basePath: Self.shapes.path)
        XCTAssertFalse(rendered.isEmpty)
        for (file, workflow) in rendered.sorted(by: { $0.key < $1.key }) {
            try assertValidPackageWorkflow(workflow, "shapes/\(file)")
        }
    }

    // MARK: - Helpers

    /// Checks that hold for every workflow of the Shapes package (`packagePath: Packages/Shapes`, `tagPrefix: shapes/`).
    func assertValidPackageWorkflow(_ workflow: String, _ name: String, file: StaticString = #filePath, line: UInt = #line) throws {
        guard let parsed = try assertValidWorkflow(workflow, name, file: file, line: line) else { return }

        // Named after the module, so the packages' workflows can be told apart in the Actions tab.
        let workflowName = parsed["name"] as? String
        XCTAssertTrue(workflowName?.hasPrefix("Shapes ") == true, "\(name) is named \(workflowName ?? "nothing")", file: file, line: line)

        // Runs inside the package, and only for the pull requests that change it.
        let workingDirectory = ((parsed["defaults"] as? [String: Any])?["run"] as? [String: Any])?["working-directory"] as? String
        XCTAssertEqual(workingDirectory, "Packages/Shapes", "\(name) doesn't run in the package", file: file, line: line)
        let pullRequest = (parsed["on"] as? [String: Any])?["pull_request"] as? [String: Any]
        XCTAssertEqual(pullRequest?["paths"] as? [String], ["Packages/Shapes/**"], "\(name) runs for other packages' pull requests", file: file, line: line)

        // Relative artifact paths are resolved from the repository root, not the default working directory.
        let jobs = parsed["jobs"] as? [String: Any] ?? [:]
        for (jobName, job) in jobs {
            for step in (job as? [String: Any])?["steps"] as? [[String: Any]] ?? [] {
                guard let uses = step["uses"] as? String, uses.contains("upload-artifact") || uses.contains("download-artifact") else { continue }
                let path = (step["with"] as? [String: Any])?["path"] as? String
                let isAbsolute = path.map { $0.hasPrefix("/") || $0.hasPrefix("~") || $0.hasPrefix("${{") } ?? false
                XCTAssertTrue(
                    isAbsolute || path == "Packages/Shapes" || path?.hasPrefix("Packages/Shapes/") == true,
                    "\(name) job \(jobName) uses \(uses) with path \(path ?? "nothing"), outside the package", file: file, line: line
                )
            }
        }

        // Only the package's own releases, tagged shapes/<version>, publish it.
        for releaseCheck in workflow.components(separatedBy: "\n").filter({ $0.contains("== 'release'") || $0.contains("== \"release\"") }) {
            XCTAssertTrue(releaseCheck.contains("shapes/"), "\(name) reacts to other packages' releases: \(releaseCheck)", file: file, line: line)
        }
    }
}
