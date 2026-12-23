@testable import FishyJoesExecute
import Foundation
import XCTest

/// Guards the CI workflows that `fishy-joes generate` installs for a single-package repository.
class RootWorkflowTests: XCTestCase {
    static let testAPI = WorkflowRendering.repoRoot.appendingPathComponent("integration-tests/TestAPI")

    func testRootWorkflowsMatchTestAPI() throws {
        try assertRenderedWorkflowsMatchCommitted(
            package: Self.testAPI,
            "If the change is intended, regenerate integration-tests/TestAPI and commit the result, so the diff shows what every single-package repository gets."
        )
    }

    /// `fishy-joes generate` copies `bindings/workflows/GENERATED-*.yaml` to `.github/workflows`.
    func testTestAPIInstalledWorkflowsMatchBindings() throws {
        let bindings = try WorkflowRendering.contentsOfFiles(in: Self.testAPI.appendingPathComponent("bindings/workflows").path)
        let installed = try WorkflowRendering.contentsOfFiles(in: Self.testAPI.appendingPathComponent(".github/workflows").path)
            .filter { $0.key.hasPrefix("GENERATED-") }
        XCTAssertEqual(installed, bindings)
    }

    func testTestAPIWorkflowsAreValidRootWorkflows() throws {
        let rendered = try WorkflowRendering.renderWorkflows(basePath: Self.testAPI.path)
        for (file, workflow) in rendered {
            try assertValidRootWorkflow(workflow, "testapi/\(file)")
        }
    }

    // MARK: - Helpers

    /// Checks that hold for every workflow installed in a single-package repository.
    func assertValidRootWorkflow(_ workflow: String, _ name: String, file: StaticString = #filePath, line: UInt = #line) throws {
        _ = try assertValidWorkflow(workflow, name, file: file, line: line)

        // A root workflow is triggered by events, never called by another workflow, so `inputs` is always empty there.
        // An expression that reads it would only work by accident.
        XCTAssertFalse(workflow.contains("inputs."), "\(name) refers to workflow inputs", file: file, line: line)
        XCTAssertFalse(workflow.contains("workflow_call"), "\(name) is a called workflow", file: file, line: line)
    }
}
