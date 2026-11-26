import ArgumentParser
import FishyJoesCore
import Foundation
import SourceryDataModel
import swsh

public class CodeGen: ParsableCommand {
    @Flag(name: .shortAndLong, help: "suppress verbose output")
    var quiet = false

    @Flag(name: [.long, .customLong("node-js")], inversion: .prefixedNo, help: "Generate a NodeJS N-API based node package")
    var nodejs = false

    @Flag(name: .long, inversion: .prefixedNo, help: "Generate a Web-assembly based node package")
    var wasm = false

    @Flag(name: .long, inversion: .prefixedNo, help: "Generate a Kotlin package")
    var kotlin = false

    @Flag(name: .long, inversion: .prefixedNo, help: "Generate a Kotlin package without android support (much faster)")
    var kotlinFast = false

    @Flag(name: [.long, .customLong("C🗡️")], inversion: .prefixedNo, help: "Generate a C# Package")
    var cSharp = false

    @Flag(name: .long, inversion: .prefixedNo, help: "Generate a Dart package")
    var dart = false

    @Flag(name: .long, inversion: .prefixedNo, help: "Generate a Python package")
    var python = false

    @Flag(name: [.long, .customLong("wasmopt")], inversion: .prefixedNo, help: "Additional wasm optimizations (takes some time)")
    var wasmOpt = true

    @Flag(name: .long, help: "build macOS libraries for both x64_64 and arm64")
    var fat = false

    @Flag(name: .long, help: "Build library in debug mode")
    var debug = false

    @Flag(name: .long, inversion: .prefixedNo, help: "Use swiftly to select correct toolchain version when building for relevant platforms (wasm, android and linux)")
    var swiftly = true

    @Option(name: .long, help: "Update version number of generated package.")
    var version: String?

    @Flag(name: .long, help: #"Disable parallelism for swift build. (If you get a "FishyJoesCommonRuntime-Swift.h" or "TestAPI-Swift.h" file not found error, try this option)"#)
    var disableParallelism = false

    enum BuildStep: String, CaseIterable, ExpressibleByArgument {
        case generate, build, test, pack
    }

    let codeCoveragePath = ProcessInfo.processInfo.environment["FISHYJOES_COVERAGE_PATH"]

    @Argument(
        help: """
            one or more of:
             - generate: run sourcery code-generation step
             - build: compile generated bindings into a dynamic library
             - test: execute the library test suite for each specified language target
             - pack: create a package of the appropriate type for each specified language target

            """
    )
    var buildStep: [BuildStep] = [.generate]

    enum CodingKeys: CodingKey {
        case quiet
        case nodejs
        case wasm
        case kotlin
        case kotlinFast
        case cSharp
        case dart
        case python
        case wasmOpt
        case version
        case buildStep
        case debug
        case swiftly
        case fat
        case disableParallelism
    }

    var dependencyConfigs: [String: ProjectConfig]!
    var config: ProjectConfig!
    var packageInfo: SwiftPackage!

    lazy var buildConfig: BuildConfiguration = {
        // the "module-bindings" subdirectory is needed to avoid this: https://stackoverflow.com/a/71759561
        let swiftBindingsRoot = "bindings/swift-interfaces/generated/\(config.module)-bindings"

        // Assemble a build configuration from passed arguments
        let localPathsNeeded = packageInfo.dependencyMap.entries.values.map(\.localPath)

        var injectedDependencies: [String: PackageDotSwiftDependency.Dependency] = [
            "FishyJoes": .init(from: fishyJoesDependency)
        ]

        for moduleName in config.requiredModules {
            guard let dependency = packageInfo.dependencyMap[moduleName] else {
                fatalError("Couldn't find module \(moduleName) in Package.swift")
            }

            // Sadly, this needs to be an absolute path because it may by used by several `Package.swift`s in different directories.
            let repoRoot = URL(fileURLWithPath: dependency.localPath).path

            injectedDependencies[moduleName] = PackageDotSwiftDependency.Dependency(from: dependency)
            injectedDependencies["\(moduleName)-bindings"] = .local(
                path: "\(repoRoot)/bindings/swift-interfaces/generated/\(moduleName)-bindings"
            )
        }
        injectedDependencies[config.module] = .local(path: URL(fileURLWithPath: ".").path)

        return BuildConfiguration(
            packagePath: swiftBindingsRoot,
            scratchPath: ".build/bindings",
            debug: debug,
            fat: fat,
            codeCoveragePath: codeCoveragePath,
            disableSwiftly: !swiftly,
            disableParallelism: disableParallelism,
            injectedSwiftDependencies: injectedDependencies
        )
    }()

    lazy var fishyJoesDependency: SwiftPackage.Dependency = {
        guard let fishyJoesDependency = packageInfo.dependencyMap["FishyJoes"] else {
            fatalError(
                """
                    Couldn't locate a FishyJoes dependency in Package.swift.
                    The bindings package must declare FishyJoes as a package dependency
                    (named exactly \"FishyJoes\") for fishy-joes to resolve.
                    """
            )
        }
        printAndFlush("Found FishyJoes at: \(fishyJoesDependency.localPath)")
        return fishyJoesDependency
    }()

    var platforms: [Platform] = []

    // Whenever any code generation takes place, generate for every language and platform, not just the ones selected for build/test
    lazy var generationPhases: [any Phases] = Platform.allCases.map(phases(for:))

    public required init() {}

    /// Create a dummy instance of the CodeGen command to provide context for package-init's templating steps
    static func forTemplating(withConfig config: ProjectConfig) throws -> CodeGen {
        let result = try parse(["generate"])
        result.config = config
        try result.validate()
        return result
    }
}

extension CodeGen {
    public func validate() throws {
        ExternalCommand.verbose = !quiet

        guard cmd("test", "-f", "Package.swift").runBool() else {
            throw ValidationError("No Package.swift found in current directory. fishy-joes must be run in the root of the bindings package")
        }

        config = try config ?? ProjectConfig.readFromFile(basePath: ".")

        // Parse swift package information from the Package.swift file for the bindings module
        let packageJSON = try cmd("swift", "package", "dump-package").runData()
        do {
            packageInfo = try JSONDecoder().decode(SwiftPackage.self, from: packageJSON)
        } catch let error {
            fatalError(
                """
                Couldn't parse the output of `swift package dump-package`: \(error)
                Check Package.swift for manifest errors (run `swift package dump-package` directly to see them),
                and that the toolchain's SwiftPM version matches what this package requires.
                """
            )
        }

        if !config.publishedManifestEnvironment.isEmpty {
            // NOTE: dump-package only evaluates the manifest, the published dependencies don't have to exist.
            let publishedPackageJSON = try cmd("swift", "package", "dump-package", addEnv: config.publishedManifestEnvironment).runData()
            do {
                let publishedPackageInfo = try JSONDecoder().decode(SwiftPackage.self, from: publishedPackageJSON)
                packageInfo = packageInfo.readingSiblingsFromCheckout(published: publishedPackageInfo)
            } catch let error {
                Log.error("Couldn't parse the published swift package: \(error)")
                fatalError()
            }
        }

        // Resolve registry dependencies first, so required modules' configs are read from where they were downloaded.
        packageInfo = try packageInfo.resolvingRegistryDependencies()

        dependencyConfigs = [config.module: config]
        for moduleName in config.requiredModules {
            guard let dependencyPath = packageInfo.dependencyMap[moduleName]?.localPath else {
                fatalError("Couldn't locate \(moduleName) in Package.swift, but it's required by fishyjoes.json")
            }
            dependencyConfigs[moduleName] = try ProjectConfig.readFromFile(basePath: dependencyPath)
        }

        if wasm {
            platforms.append(.wasm)
        }
        if nodejs {
            platforms.append(.node)
        }
        if kotlin || kotlinFast {
            platforms.append(.kotlinSystem)
        }
        if kotlin && !kotlinFast {
            platforms.append(contentsOf: Platform.AndroidArchitecture.allCases.map(Platform.kotlinAndroid))
        }
        if cSharp {
            platforms.append(.cSharp)
        }
        if dart {
            platforms.append(.dart)
        }
        if python {
            platforms.append(.python)
        }

        if !Set(buildStep).isDisjoint(with: [.build, .test, .pack]) && platforms.isEmpty {
            throw ValidationError("Must specify at least one platform when building, testing, or packing")
        }
    }

    public func run() throws {
        // Locate dependency bindings modules required by this bindings module
        var dependencyBindingsPaths: [String: String] = [config.module: "."]
        for moduleName in config.requiredModules {
            guard let dependency = packageInfo.dependencyMap[moduleName] else {
                fatalError("Couldn't locate \(moduleName) in Package.swift, but it's required by fishyjoes.json")
            }
            let dependencySourcesPath = "\(dependency.localPath)/bindings"
            dependencyBindingsPaths[moduleName] = dependencySourcesPath
        }
        // "bindings/swift-interfaces/generated/\(config.module)-bindings"
        let swiftBindingsRoot = buildConfig.packagePath

        // MARK: - Generate Step
        if buildStep.contains(.generate) {
            #if os(Windows)
            if true { // supresses a unreachable code warning
                fatalError("Code generation step is not supported on Windows. Generate source code on another platform then use steps 'build', 'test', or 'pack'")
            }
            #endif

            // Locate dependency module configuration files
            let fishyJoesModuleFiles: [String: String] = Dictionary(
                uniqueKeysWithValues: dependencyBindingsPaths.compactMap {
                    $0.key == config.module ? nil : ($0.key, "\($0.value)/swift-interfaces/generated/\($0.key).fishyjoesmodule")
                }
            )

            // Create / clean directories used by Sourcery to generate Swift and foreign language code files for the translated foreign languages
            let generatedSwiftTargets = ["WasmMainShim", "IotaInterface", "NodeInterface", "JavaInterface", "CommonInterface"]
            let pythonImportPackageName = PythonNamingConventions.moduleImportName(swift: config.module)
            let sourceLocations = generatedSwiftTargets.map {
                "\(swiftBindingsRoot)/Sources/\($0)"
            } + [
                "bindings/swift-interfaces/generated/NodeNativeShim",
                "bindings/ts/generated",
                "bindings/ts/tests/generated",
                "bindings/kotlin/generated/src/main/kotlin/com/cricut/\(config.module.lowercased())",
                "bindings/c-sharp/generated/Cricut.\(config.module)",
                "bindings/dart/generated/lib/src",
                "bindings/python/generated/src/\(pythonImportPackageName)",
            ]
            try cmd("rm", "-rf", "bindings/swift-interfaces/generated").run()
            try cmd("rm", "-rf", "bindings/ts/generated").run()
            try cmd("rm", "-rf", "bindings/ts/tests/generated").run()
            try cmd("rm", "-rf", "bindings/kotlin/generated").run()
            try cmd("rm", "-rf", "bindings/c-sharp/generated").run()
            try cmd("rm", "-rf", "bindings/dart/generated").run()
            try cmd("rm", "-rf", "bindings/python/generated").run()
            try cmd("mkdir", arguments: ["-p"] + sourceLocations).run()
            for target in generatedSwiftTargets {
                try cmd("echo")
                    .output(overwritingFile: "\(swiftBindingsRoot)/Sources/\(target)/EmptyPlaceholder.swift")
                    .run()
            }

            let packageCustomization = try cmd("cat", "bindings/swift-interfaces/Package.part.swift").runString()
            // Create Package.swift for the bindings package

            let fragment = SourceFragment(destinationPath: nil)

            func targetDeps(_ name: String) {
                for module in config.requiredModules {
                    fragment.output(#".product(name: "\#(module)-\#(name)", package: "\#(module)-bindings"),"#)
                }
            }

            fragment.output(#"// swift-tools-version:6.2"#)
            fragment.output(#"// BEGIN GENERATED CODE"#)
            fragment.blankLine()

            fragment.output(#"import PackageDescription"#)
            fragment.output(#"import Foundation"#)
            fragment.blankLine()

            fragment.output(#"let strictConcurrencyFlags: [SwiftSetting] = [.swiftLanguageMode(.v5)]"#)
            fragment.output(#"// [.enableExperimentalFeature("StrictConcurrency"), .enableUpcomingFeature("InferSendableFromCaptures")]"#)
            fragment.blankLine()

            fragment.output(#"let env = ProcessInfo.processInfo.environment"#)
            fragment.output(#"let wasmCompatibleOnly = env["WASM_ONLY"] == "1""#)
            fragment.blankLine()

            // This enum should be kept in sync with the one PackageDotSwiftDependency.swift
            fragment.outputBlock(#"enum Dependency: Codable {"#) {
                fragment.output(#"case local(path: String)"#)
                fragment.output(#"case remote(url: String, _ refSpec: RefSpec)"#)
                fragment.output(#"case registry(id: String, lowerBound: String, upperBound: String)"#)
                fragment.outputBlock(#"enum RefSpec: Codable {"#) {
                    fragment.output(#"case branch(name: String)"#)
                    fragment.output(#"case revision(name: String)"#)
                    fragment.output(#"case range(lowerBound: String, upperBound: String)"#)
                }
            }
            fragment.blankLine()

            fragment.outputBlock(#"func packageDep(_ name: String, bindings: Bool = false) -> Package.Dependency {"#) {
                fragment.output(#"let subPath = bindings ? "/bindings/swift-interfaces/generated/\(name)-bindings" : """#)
                fragment.outputBlock(#"switch env["FISHYJOES_DEPENDENCY_\(name)"] {"#) {
                    fragment.dedentedOutput(#"case .none:"#)
                    fragment.output(#"return .package(name: name, path: "../../../../../\(name)\(subPath)")"#)
                    fragment.dedentedOutput(#"case .some(let versionSpec):"#)
                    fragment.outputBlock(#"switch try! JSONDecoder().decode(Dependency.self, from: versionSpec.data(using: .utf8)!) {"#) {
                        fragment.dedentedOutput(#"case .local(let packagePath):"#)
                        fragment.output(#"return .package(name: name, path: packagePath)"#)
                        fragment.dedentedOutput(#"case let .remote(url, .branch(branch)):"#)
                        fragment.output(#"if bindings { fatalError("not supported") }"#)
                        fragment.output(#"return .package(url: url, branch: branch)"#)
                        fragment.dedentedOutput(#"case let .remote(url, .revision(revision)):"#)
                        fragment.output(#"if bindings { fatalError("not supported") }"#)
                        fragment.output(#"return .package(url: url, revision: revision)"#)
                        fragment.dedentedOutput(#"case let .remote(url, .range(lowerBound, upperBound)):"#)
                        fragment.output(#"if bindings { fatalError("not supported") }"#)
                        fragment.output(#"return .package(url: url, Version(lowerBound)!..<Version(upperBound)!)"#)
                        fragment.dedentedOutput(#"case let .registry(id, lowerBound, upperBound):"#)
                        fragment.output(#"if bindings { fatalError("not supported") }"#)
                        fragment.output(#"return .package(id: id, Version(lowerBound)!..<Version(upperBound)!)"#)
                    }
                }
            }
            fragment.blankLine()

            // Products of a registry package have to be referred to by its registry identity. This includes the product of
            // the module itself, its bindings are built from a registry release when a dependent module is built.
            fragment.outputBlock(#"func productPackage(_ name: String) -> String {"#) {
                fragment.output(#"guard let versionSpec = env["FISHYJOES_DEPENDENCY_\(name)"] else { return name }"#)
                fragment.outputBlock(#"if case let .registry(id, _, _) = try! JSONDecoder().decode(Dependency.self, from: versionSpec.data(using: .utf8)!) {"#) {
                    fragment.output(#"return id"#)
                }
                fragment.output(#"return name"#)
            }
            fragment.blankLine()

            fragment.outputBlock(#"var package = Package("#) {
                fragment.output(#"name: "\#(config.module)-bindings","#)
                fragment.output(#"platforms: [.macOS(.v13), .iOS(.v15)],"#)
                fragment.outputBlock(#"products: ["#, newLineTerminated: false) {
                    fragment.output(#".library(name: "\#(config.module)-node", type: wasmCompatibleOnly ? nil : .dynamic, targets: ["\#(config.module)_NodeInterface"]),"#)
                }
                fragment.outputBlock(#" + ("#, closeWith: "),") {
                    fragment.outputBlock(#"wasmCompatibleOnly ? [] : ["#) {
                        fragment.output(#".library(name: "\#(config.module)-java", type: .dynamic, targets: ["\#(config.module)_JavaInterface"]),"#)
                        fragment.output(#".library(name: "\#(config.module)-iota", type: .dynamic, targets: ["\#(config.module)_IotaInterface"]),"#)
                    }
                }
                fragment.outputBlock(#"dependencies: ["#, closeWith: "],") {
                    for module in config.requiredModules {
                        fragment.output(#"packageDep("\#(module)-bindings", bindings: true),"#)
                    }
                    for module in config.requiredModules {
                        fragment.output(#"packageDep("\#(module)"),"#)
                    }
                    fragment.output(#"packageDep("\#(config.module)"),"#)
                    fragment.output(#"packageDep("FishyJoes"),"#)
                }
                fragment.outputBlock(#"targets: ["#, newLineTerminated: false) {
                    fragment.outputBlock(".target(", closeWith: "),") {
                        fragment.output(#"name: "\#(config.module)_CommonInterface","#)
                        fragment.outputBlock(#"dependencies: ["#, closeWith: "],") {
                            for module in config.requiredModules {
                                fragment.output(#".product(name: "\#(module)", package: productPackage("\#(module)")),"#)
                            }
                            fragment.output(#".product(name: "\#(config.module)", package: productPackage("\#(config.module)")),"#)
                        }
                        fragment.output(#"path: "Sources/CommonInterface","#)
                        fragment.output(#"swiftSettings: strictConcurrencyFlags"#)
                    }
                    fragment.outputBlock(#".target("#, closeWith: "),") {
                        fragment.output(#"name: "\#(config.module)_NodeInterface","#)
                        fragment.outputBlock(#"dependencies: ["#, closeWith: "],") {
                            targetDeps("node")
                            fragment.output(#".target(name: "\#(config.module)_CommonInterface"),"#)
                            fragment.output(#".product(name: "\#(config.module)", package: productPackage("\#(config.module)")),"#)
                            fragment.output(#".product(name: "FishyJoesNodeRuntime", package: "FishyJoes"),"#)
                        }
                        fragment.output(#"path: "Sources/NodeInterface","#)
                        fragment.output(#"swiftSettings: strictConcurrencyFlags,"#)
                        fragment.outputBlock(#"linkerSettings: ["#, closeWith: #"]"#) {
                            for module in config.requiredModules {
                                fragment.output(#".linkedLibrary("\#(module)", .when(platforms: [.macOS, .linux, .windows])),"#)
                            }
                            for extraLibrary in config.extraDynamicLibraries {
                                fragment.output(#".linkedLibrary("\#(extraLibrary)", .when(platforms: [.macOS, .linux, .windows])),"#)
                            }
                        }
                    }
                }
                fragment.outputBlock(#" + ("#, closeWith: #"),"#) {
                    fragment.outputBlock(#"wasmCompatibleOnly ? ["#, newLineTerminated: false) {
                        fragment.outputBlock(#".executableTarget("#, closeWith: "),") {
                            fragment.output(#"name: "\#(config.module)_WasmMainShim","#)
                            fragment.output(#"dependencies: [.target(name: "\#(config.module)_NodeInterface")],"#)
                            fragment.output(#"path: "Sources/WasmMainShim","#)
                            fragment.output(#"swiftSettings: strictConcurrencyFlags"#)
                        }
                    }
                    fragment.outputBlock(#" : ["#) {
                        fragment.outputBlock(#".target("#, closeWith: "),") {
                            fragment.output(#"name: "\#(config.module)_JavaInterface","#)
                            fragment.outputBlock(#"dependencies: ["#, closeWith: "],") {
                                targetDeps("java")
                                fragment.output(#".target(name: "\#(config.module)_CommonInterface"),"#)
                                fragment.output(#".product(name: "\#(config.module)", package: productPackage("\#(config.module)")),"#)
                                fragment.output(#".product(name: "FishyJoesJavaRuntime", package: "FishyJoes"),"#)
                            }
                            fragment.output(#"path: "Sources/JavaInterface","#)
                            fragment.output(#"swiftSettings: strictConcurrencyFlags,"#)
                            fragment.outputBlock(#"linkerSettings: ["#, closeWith: #"]"#) {
                                for module in config.requiredModules {
                                    fragment.output(#".linkedLibrary("\#(module)"),"#)
                                }
                                for extraLibrary in config.extraDynamicLibraries {
                                    fragment.output(#".linkedLibrary("\#(extraLibrary)"),"#)
                                }
                            }
                        }
                        fragment.outputBlock(#".target("#, closeWith: "),") {
                            fragment.output(#"name: "\#(config.module)_IotaInterface","#)
                            fragment.outputBlock(#"dependencies: ["#, closeWith: "],") {
                                targetDeps("iota")
                                fragment.output(#".target(name: "\#(config.module)_CommonInterface"),"#)
                                fragment.output(#".product(name: "\#(config.module)", package: productPackage("\#(config.module)")),"#)
                                fragment.output(#".product(name: "FishyJoesIotaRuntime", package: "FishyJoes"),"#)
                            }
                            fragment.output(#"path: "Sources/IotaInterface","#)
                            fragment.output(#"swiftSettings: strictConcurrencyFlags,"#)
                            fragment.outputBlock(#"linkerSettings: ["#, closeWith: #"]"#) {
                                for module in config.requiredModules {
                                    fragment.output(#".linkedLibrary("\#(module)"),"#)
                                }
                                for extraLibrary in config.extraDynamicLibraries {
                                    fragment.output(#".linkedLibrary("\#(extraLibrary)"),"#)
                                }
                            }
                        }
                    }
                }
                fragment.output(#"swiftLanguageModes: [.v5]"#)
            }
            fragment.output(#"// END GENERATED CODE"#)
            fragment.output(#"// Below is copied from bindings/swift-interfaces/Package.part.swift"#)

            fragment.output(packageCustomization)

            try cmd("cat")
                .output(overwritingFile: "\(swiftBindingsRoot)/Package.swift")
                .input(fragment.contents).run()

            let localFishyJoesPath = packageInfo.dependencyMap["FishyJoes"]!.localPath
            let sourceryDataModelSwift = try String(
                contentsOfFile: "\(localFishyJoesPath)/Sources/SourceryDataModel/SourceryDataModel.swift"
            )

            let sourceryTemplate = """
                <%
                \(sourceryDataModelSwift)
                try SourceryTemplateContext(context).dump()
                %>
                """
            let templatePath = "\(NSTemporaryDirectory())/fishyjoes-\(UUID()).swifttemplate"
            try cmd("cat")
                .input(sourceryTemplate)
                .output(overwritingFile: templatePath)
                .run()
            defer { try? FileManager.default.removeItem(atPath: templatePath) }

            try sourceryCommand(sourceryDumpArguments(templatePath: templatePath)).run()

            // Read the sourcery dump, and do type-directed code generation
            let sourceryDump = try cmd("cat")
                .input(fromFile: ".build/sourcery-dump/sourcery-dump.json")
                .runJSON(SourceryTemplateContext.self)
            let context = FishyJoesContext(
                context: sourceryDump,
                module: config.module,
                requiredModulePaths: fishyJoesModuleFiles,
                extraDynamicLibraries: config.extraDynamicLibraries
            )

            for (path, contents, createIntermediateDirectories) in SourceFragment.combine(fragments: context.translateAll()) {
                guard let path = path else {
                    fatalError("generated source fragment with no output path. Contents: \(contents)")
                }
                let outputURL = URL(fileURLWithPath: "bindings/\(path)", isDirectory: false)
                print("writing \(outputURL.path) \(createIntermediateDirectories)")
                if createIntermediateDirectories {
                    try FileManager.default.createDirectory(
                        at: outputURL.deletingLastPathComponent(),
                        withIntermediateDirectories: true
                    )
                }
                try contents.write(
                    to: outputURL,
                    atomically: false,
                    encoding: .utf8
                )
            }

            let packageInit = try FileTemplater(
                config: config,
                phasesList: generationPhases,
                swiftPackage: packageInfo,
                includeFilesNotMarkedAsGenerated: false
            )
            try packageInit.installTemplate()

            // A package in a subdirectory installs its workflows, prefixed with its module name, at the repository root.
            let workflowsPath: String
            let workflowPrefix: String
            if let packagePath = config.packagePath {
                let repositoryRoot = packagePath.split(separator: "/").map { _ in ".." }.joined(separator: "/")
                workflowsPath = "\(repositoryRoot)/.github/workflows"
                workflowPrefix = "\(config.module)-"
            } else {
                workflowsPath = ".github/workflows"
                workflowPrefix = ""
            }
            try cmd("mkdir", "-p", workflowsPath).run()
            for workflow in try FileManager.default.contentsOfDirectory(atPath: workflowsPath) {
                if workflow.hasPrefix("\(workflowPrefix)GENERATED-") {
                    try cmd("rm", "\(workflowsPath)/\(workflow)").run()
                }
            }
            for workflow in try FileManager.default.contentsOfDirectory(atPath: "bindings/workflows") {
                if workflow.hasPrefix("GENERATED-"), workflow.hasSuffix(".yaml") {
                    try cmd("cp", "bindings/workflows/\(workflow)", "\(workflowsPath)/\(workflowPrefix)\(workflow)").run()
                }
            }
        }

        // MARK: - Build Step

        let allBuildPhases = platforms.map(phases(for:))

        if buildStep.contains(.build) {
            markPhase("preBuildPhase")
            try allBuildPhases.forEach { try $0.preBuildPhase() }
            markPhase("buildSwiftPhase")
            try allBuildPhases.forEach { try $0.buildSwiftPhase() }
            markPhase("preInstallPhase")
            try allBuildPhases.forEach { try $0.preInstallPhase() }
            markPhase("installPhase")
            try allBuildPhases.forEach { try $0.installPhase() }
            markPhase("compileHostLanguagePhase")
            try allBuildPhases.forEach { try $0.compileHostLanguagePhase() }
        }

        // MARK: - Test Step
        if buildStep.contains(.test) {
            markPhase("preTestPhase")
            try allBuildPhases.forEach { try $0.preTestPhase() }
            markPhase("testPhase")
            try allBuildPhases.forEach { try $0.testPhase() }
        }

        // MARK: - Pack Step
        if buildStep.contains(.pack) {
            markPhase("packPhase")
            try allBuildPhases.forEach { try $0.packPhase() }
        }
    }

    private func sourceryCommand(_ arguments: [String]) -> Command {
        switch config.sourceryOverride {
        case .none:
            return cmd("mint", arguments: ["run", "--verbose", "krzysztofzablocki/Sourcery@2.3.0"] + arguments)
        case .some(.remote(let remoteSpec)):
            return cmd("mint", arguments: ["run", "--verbose", remoteSpec] + arguments)
        case .some(.local(let path)):
            return cmd(path ?? "sourcery", arguments: arguments)
        }
    }

    func phases(for platform: Platform) -> any Phases {
        switch platform {
        case .wasm, .node:
            return NodePhases(platform: platform, options: self)
        case .kotlinSystem, .kotlinAndroid:
            return KotlinPhases(platform: platform, options: self)
        case .cSharp:
            return CSharpPhases(platform: platform, options: self)
        case .dart:
            return DartPhases(platform: platform, options: self)
        case .python:
            return PythonPhases(platform: platform, options: self)
        }
    }

    func markPhase(_ name: String) {
        Log.info("Phase \(name)")
    }
}

extension CodeGen {
    /// The arguments of the Sourcery run that dumps the types of the package's sources to `.build/sourcery-dump/`.
    func sourceryDumpArguments(templatePath: String) -> [String] {
        // The sources to translate
        let translateeSources = "Sources/"

        return [
            quiet ? "-q" : nil,
            "--disableCache",
            "--parseDocumentation",
            "--sources", translateeSources,
            "--templates", templatePath,
            "--output", ".build/sourcery-dump/"
        ].compactMap { $0 } + config.additionalSources.flatMap { sources in
            // The sources of targets outside Sources/, e.g. a package sharing its sources with another one.
            ["--sources", sources]
        } + config.excludeSources.flatMap { exclude in
            var basePath = translateeSources
            if !basePath.hasSuffix("/") {
                basePath += "/"
            }
            let path = basePath + exclude
            return ["--exclude-sources", path]
        }
    }
}
