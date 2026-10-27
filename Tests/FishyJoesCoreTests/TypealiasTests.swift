@testable import FishyJoesCore
import Foundation
import SourceryDataModel
import XCTest

/// Typealiases exported by a module, written to its `.fishyjoesmodule` so that modules requiring it can resolve them.
///
/// The Sourcery dumps are built here as Sourcery would report these sources:
///
///     // Module Base
///     /// <!-- FishyJoes.export(Point) -->
///     public struct Point {
///         public var x: Double
///         /// <!-- FishyJoes.export(create) -->
///         public init(x: Double)
///     }
///     /// <!-- FishyJoes.export(Location) -->
///     public typealias Location = Point
///     /// Not exported.
///     public typealias Position = Point
///
///     // Module App, requiring Base
///     /// <!-- FishyJoes.export(App) -->
///     public enum App {
///         /// <!-- FishyJoes.export(origin) -->
///         public static func origin() -> Location
///         /// <!-- FishyJoes.export(distance) -->
///         public static func distance(to location: Base.Location) -> Double
///     }
class TypealiasTests: XCTestCase {
    func testExportedTypealiasesAreWrittenToModuleInfo() throws {
        let moduleInfo = try translatedModuleInfo(module: "Base", context: baseContext(typealiases: [
            alias("Position", to: "Point", documentation: ["Not exported."]),
            alias("Location", to: "Point", documentation: ["<!-- FishyJoes.export(Location) -->"]),
        ]))

        let typealiases = try XCTUnwrap(moduleInfo.typealiases)
        XCTAssertEqual(typealiases.map(\.name), ["Location"])
        XCTAssertEqual(typealiases.first?.type, .named(.init(name: "Point", module: nil)))
    }

    /// A module without exported typealiases writes the same `.fishyjoesmodule` as before they were exported.
    func testModuleInfoWithoutExportedTypealiasesHasNoKey() throws {
        let json = try translatedModuleInfoJSON(module: "Base", context: baseContext(typealiases: [
            alias("Position", to: "Point", documentation: []),
        ]))
        let object = try XCTUnwrap(try JSONSerialization.jsonObject(with: json) as? [String: Any])
        XCTAssertEqual(object.keys.sorted(), ["typeScriptAnnotations", "types"])
    }

    /// A `.fishyjoesmodule` written before typealiases were exported can still be read.
    func testModuleInfoWithoutKeyCanBeRead() throws {
        let json = try translatedModuleInfoJSON(module: "Base", context: baseContext(typealiases: []))
        XCTAssertNil(try JSONDecoder().decode(ModuleInfo.self, from: json).typealiases)
    }

    func testRequiredModuleTypealiasesResolve() throws {
        let app = try translatedApp(requiring: baseContext(typealiases: [
            alias("Position", to: "Point", documentation: []),
            alias("Location", to: "Point", documentation: ["<!-- FishyJoes.export(Location) -->"]),
        ]))
        let point = BetterType.named(.init(name: "Point", module: "Base"))

        // Both as `Location` and as `Base.Location`, like the types of a required module.
        XCTAssertEqual(try app.tryResolve(type: .named(.init(name: "Location", module: nil))).sourceType, point)
        XCTAssertEqual(try app.tryResolve(type: .named(.init(name: "Base.Location", module: nil))).sourceType, point)
        XCTAssertThrowsError(try app.tryResolve(type: .named(.init(name: "Position", module: nil))))
    }

    // MARK: - Translation

    func translatedModuleInfoJSON(module: String, context: SourceryTemplateContext) throws -> Data {
        let fishyJoesContext = FishyJoesContext(context: context, module: module, requiredModulePaths: [:], extraDynamicLibraries: [])
        let fragment = try XCTUnwrap(fishyJoesContext.translateAll().first { $0.destinationPath?.hasSuffix(".fishyjoesmodule") == true })
        return Data(fragment.contents.utf8)
    }

    func translatedModuleInfo(module: String, context: SourceryTemplateContext) throws -> ModuleInfo {
        try JSONDecoder().decode(ModuleInfo.self, from: translatedModuleInfoJSON(module: module, context: context))
    }

    /// Translates App, requiring Base translated from `base`, and returns its context to resolve types with.
    func translatedApp(requiring base: SourceryTemplateContext) throws -> FishyJoesContext {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let baseModuleFile = directory.appendingPathComponent("Base.fishyjoesmodule")
        try translatedModuleInfoJSON(module: "Base", context: base).write(to: baseModuleFile)

        let app = FishyJoesContext(
            context: try appContext(),
            module: "App",
            requiredModulePaths: ["Base": baseModuleFile.path],
            extraDynamicLibraries: []
        )
        // Translating resolves App's functions, which refer to Base's typealias.
        _ = app.translateAll()
        return app
    }

    // MARK: - Sourcery dumps

    func baseContext(typealiases: [[String: Any]]) throws -> SourceryTemplateContext {
        let x = variable("x", type: typeName("Double"), documentation: [])
        let initializer = method(
            "init(x:)", callName: "init",
            parameters: [parameter("x", type: typeName("Double"))],
            returnType: typeName("Point"),
            isInitializer: true, isStatic: false,
            documentation: ["<!-- FishyJoes.export(create) -->"]
        )
        let point = type(
            "Point", kind: "struct",
            documentation: ["<!-- FishyJoes.export(Point) -->"],
            methods: [initializer], storedVariables: [x]
        )
        return try decode(["types": [point], "functions": [], "typealiases": typealiases])
    }

    func appContext() throws -> SourceryTemplateContext {
        let origin = method(
            "origin()", callName: "origin",
            parameters: [],
            returnType: typeName("Location"),
            documentation: ["<!-- FishyJoes.export(origin) -->"]
        )
        let distance = method(
            "distance(to:)", callName: "distance",
            parameters: [parameter("location", label: "to", type: typeName("Base.Location"))],
            returnType: typeName("Double"),
            documentation: ["<!-- FishyJoes.export(distance) -->"]
        )
        let app = type("App", kind: "enum", documentation: ["<!-- FishyJoes.export(App) -->"], methods: [origin, distance], storedVariables: [])
        return try decode(["types": [app], "functions": [], "typealiases": []])
    }

    func decode(_ context: [String: Any]) throws -> SourceryTemplateContext {
        try JSONDecoder().decode(SourceryTemplateContext.self, from: JSONSerialization.data(withJSONObject: context))
    }

    func typeName(_ name: String) -> [String: Any] {
        ["unwrappedTypeName": name, "isVoid": false, "isOptional": false]
    }

    func alias(_ name: String, to target: String, documentation: [String]) -> [String: Any] {
        ["name": name, "typeName": typeName(target), "documentation": documentation]
    }

    func type(_ name: String, kind: String, documentation: [String], methods: [[String: Any]], storedVariables: [[String: Any]]) -> [String: Any] {
        [
            "kind": [kind: [String: Any]()],
            "name": typeName(name),
            "globalName": name,
            "documentation": documentation,
            "methods": methods,
            "rawMethods": methods,
            "storedVariables": storedVariables,
            "rawVariables": storedVariables,
            "computedVariables": [],
            "implements": [],
            "based": [],
            "cases": [],
        ]
    }

    func method(
        _ name: String, callName: String, parameters: [[String: Any]], returnType: [String: Any],
        isInitializer: Bool = false, isStatic: Bool = true, documentation: [String]
    ) -> [String: Any] {
        [
            "name": name,
            "callName": callName,
            "parameters": parameters,
            "returnTypeName": returnType,
            "isInitializer": isInitializer,
            "isMutating": false,
            "isNonisolated": false,
            "documentation": documentation,
            "accessLevel": "public",
            "modifiers": [],
            "definedInExtension": false,
            "isStatic": isStatic,
            "isThrowing": false,
            "isAsync": false,
            "attributes": [],
        ]
    }

    func parameter(_ name: String, label: String? = nil, type: [String: Any]) -> [String: Any] {
        ["name": name, "argumentLabel": label ?? name, "typeName": type]
    }

    func variable(_ name: String, type: [String: Any], documentation: [String]) -> [String: Any] {
        [
            "name": name,
            "typeName": type,
            "isMutable": true,
            "isComputed": false,
            "documentation": documentation,
            "readAccessLevel": "public",
            "writeAccessLevel": "public",
            "modifiers": [],
            "definedInExtension": false,
            "isStatic": false,
            "isThrowing": false,
            "isAsync": false,
            "attributes": [],
        ]
    }
}
