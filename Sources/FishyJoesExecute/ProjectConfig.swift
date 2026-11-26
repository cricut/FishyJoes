import ArgumentParser
import Foundation
import swsh
import Yams

struct ProjectConfig: Codable {
    let module: String
    let publishRepository: String?
    // Directory of this package inside `publishRepository`, set when the repository publishes several packages.
    let packagePath: String?
    // Prefix of this package's release tags, e.g. `widgets/` for a release tagged `widgets/1.2.0`.
    let tagPrefix: String
    let requiredModules: [String]
    let extraDynamicLibraries: [String]
    let excludeSources: [String]
    // Environment in which the package's manifest describes it as published, e.g. depending on the packages published
    // from other directories of `publishRepository` by registry identity instead of by path. When set, those packages
    // are read from their directories while generated code refers to the versions the published manifest requires.
    let publishedManifestEnvironment: [String: String]
    // Directories translated in addition to Sources/, relative to the package, for targets whose sources are elsewhere.
    let additionalSources: [String]

    // TODO: generalize this to a more flexible hook system
    let ciPreCheckoutHook: String?
    let ciPreBuildHook: String?
    let ciPostBuildHook: String?

    let ciEnableSPMCache: Bool

    let flexibleVersions: Bool

    // Sometimes sourcery has conflicts with a particular macos or xcode
    // version, so while not recommended normally, this can be used to work
    // around temporary problems.
    let sourceryOverride: SourceryOverride?

    let ciRunners: CIRunners?

    let packageRegistries: PackageRegistries?

    // Pull requests from branches starting with this prefix skip the build jobs, e.g. release pull requests that refer to
    // dependency versions that aren't published yet, built by the release workflow instead.
    let ciSkipPullRequestBranchPrefix: String?

    // Authorization that may be needed to fetch any dependencies of the library
    let ciDependencyAuth: CIDependencyAuth?

    enum SourceryOverride {
        case local(String?) // Local sourcery binary. Will search PATH if nil
        case remote(String) // Run a specific version using mint
    }

    struct CIRunners: Codable {
        let macos: String
        let ubuntu: String
        let windows: String

        static let defaults = CIRunners(macos: "macos-26", ubuntu: "ubuntu-22.04", windows: "windows-2025")
    }

    struct CIDependencyAuth: Codable {
        let user: String?
        let token: String
    }

    struct PackageRegistries: Codable {
        let pythonIndexName: String?
    }

    static func readFromFile(basePath: String) throws -> ProjectConfig {
        guard let configData = try? cmd("cat", "\(basePath)/bindings/fishy-joes.yaml").runString() else {
            throw ValidationError("missing config file \(basePath)/bindings/fishy-joes.yaml")
        }
        guard let configObject = try? Yams.load(yaml: configData),
              let configDictionary = configObject as? [String: Any]
        else {
            Log.error("fishy-joes.yaml root object must be a dictionary. Should be something like (almost all fields optional):")
            Log.error("---")
            Log.error("module: CriMyModule")
            Log.error("requiredModules:")
            Log.error("  - CriOtherModule")
            Log.error("excludeSources:")
            Log.error("  - SomeFile.swift")
            Log.error("  - Some/Directory/")
            Log.error("publishedManifestEnvironment:")
            Log.error("  USE_REGISTRY: '1'")
            Log.error("additionalSources:")
            Log.error("  - Some/Package/Sources/")
            Log.error("CIPreCheckoutHook: |")
            Log.error("  echo 'doing CI work in bash before checkout'")
            Log.error("CIPreBuildHook: |")
            Log.error("  echo 'doing CI work in bash'")
            Log.error("CIPostBuildHook: |")
            Log.error("  echo 'doing more CI work in bash'")
            Log.error("CISkipPullRequestBranchPrefix: releases/")
            Log.error("CIEnableSPMCache: false  # default")
            Log.error("CIRunners:")
            Log.error("  macos: \(CIRunners.defaults.macos)  # default")
            Log.error("  ubuntu: \(CIRunners.defaults.ubuntu)  # default")
            Log.error("  windows: \(CIRunners.defaults.windows)  # default")
            Log.error("packageRegistries:")
            Log.error("  pythonIndexName: \"testpypi\"")
            throw ValidationError("invalid YAML")
        }
        guard let moduleObj = configDictionary["module"] else {
            throw ValidationError("fishy-joes.yaml missing key `module`. Should be the name of the library target you're exporting.")
        }
        guard let module = moduleObj as? String else {
            throw ValidationError("fishy-joes.yaml value for key `module` is not a string. Should be the name of the library target you're exporting.")
        }
        let publishRepository = try configDictionary["publishRepository"].map { obj -> String in
            guard let str = obj as? String else {
                throw ValidationError("fishy-joes.yaml value for key `publishRepository` is not a string")
            }
            return str
        }
        let packagePath = try configDictionary["packagePath"].map { obj -> String in
            guard let str = obj as? String else {
                throw ValidationError("fishy-joes.yaml value for key `packagePath` is not a string")
            }
            return str
        }
        let tagPrefix = try configDictionary["tagPrefix"].map { obj -> String in
            guard let str = obj as? String else {
                throw ValidationError("fishy-joes.yaml value for key `tagPrefix` is not a string")
            }
            return str
        }
        let requiredModules = try configDictionary["requiredModules"].map { obj -> [String] in
            guard let list = obj as? [String] else {
                throw ValidationError("fishy-joes.yaml value for key `requiredModules` is not an array of module names")
            }
            return list
        }
        let extraDynamicLibraries = try configDictionary["extraDynamicLibraries"].map { obj -> [String] in
            guard let list = obj as? [String] else {
                throw ValidationError("fishy-joes.yaml value for key `extraDynamicLibraries` is not an array of file names")
            }
            return list
        }
        let excludeSources = try configDictionary["excludeSources"].map { obj -> [String] in
            guard let list = obj as? [String] else {
                throw ValidationError("fishy-joes.yaml value for key `excludeSources` is not an array of file or directory paths")
            }
            return list
        }
        let publishedManifestEnvironment = try configDictionary["publishedManifestEnvironment"].map { obj -> [String: String] in
            guard let dict = obj as? [String: Any] else {
                throw ValidationError("fishy-joes.yaml value for key `publishedManifestEnvironment` is not a dictionary of environment variables")
            }
            return try dict.mapValues { value in
                switch value {
                case let string as String: return string
                case let int as Int: return String(int)
                case let bool as Bool: return String(bool)
                default:
                    throw ValidationError("fishy-joes.yaml value for key `publishedManifestEnvironment` has a value that isn't a string: \(value)")
                }
            }
        }
        let additionalSources = try configDictionary["additionalSources"].map { obj -> [String] in
            guard let list = obj as? [String] else {
                throw ValidationError("fishy-joes.yaml value for key `additionalSources` is not an array of directory paths")
            }
            return list
        }
        let ciPreCheckoutHook = try configDictionary["CIPreCheckoutHook"].map { obj -> String in
            guard let hook = obj as? String else {
                throw ValidationError("fishy-joes.yaml value for key `CIPreCheckoutHook` is not a (string) bash script")
            }
            return hook
        }
        let ciPreBuildHook = try configDictionary["CIPreBuildHook"].map { obj -> String in
            guard let hook = obj as? String else {
                throw ValidationError("fishy-joes.yaml value for key `CIPreBuildHook` is not a (string) bash script")
            }
            return hook
        }
        let ciPostBuildHook = try configDictionary["CIPostBuildHook"].map { obj -> String in
            guard let hook = obj as? String else {
                throw ValidationError("fishy-joes.yaml value for key `CIPostBuildHook` is not a (string) bash script")
            }
            return hook
        }
        let ciEnableSPMCache = (configDictionary["CIEnableSPMCache"] as? Bool) ?? false
        let flexibleVersions = (configDictionary["flexibleVersions"] as? Bool) ?? false
        let sourceryOverride = try configDictionary["sourceryOverride"].map { obj -> SourceryOverride in
            let dict = obj as? [String: Any]
            if let remote = dict?["remote"] as? String {
                return .remote(remote)
            } else if let path = dict?["local"] as? String {
                return .local(path)
            } else if dict?["local"] is NSNull {
                return .local(nil)
            } else {
                throw ValidationError(#"fishy-joes.yaml value for key `sourceryOverride` is \#(obj), not e.g. `{"remote": "krzysztofzablocki/Sourcery@x.y.z"}`, `{"local": "/path/to/sourcery"}`, or `{"local": null}`"#)
            }
        }
        let ciRunners = try configDictionary["CIRunners"].map { obj -> CIRunners in
            guard let dict = obj as? [String: Any] else {
                throw ValidationError("fishy-joes.yaml value for key `CIRunners` is not a [String: String] dictionary")
            }
            return CIRunners(
                macos: dict["macos"] as? String ?? CIRunners.defaults.macos,
                ubuntu: dict["ubuntu"] as? String ?? CIRunners.defaults.ubuntu,
                windows: dict["windows"] as? String ?? CIRunners.defaults.windows,
            )
        }
        let ciSkipPullRequestBranchPrefix = try configDictionary["CISkipPullRequestBranchPrefix"].map { obj -> String in
            guard let prefix = obj as? String else {
                throw ValidationError("fishy-joes.yaml value for key `CISkipPullRequestBranchPrefix` is not a string")
            }
            return prefix
        }
        let ciDependencyAuth = try configDictionary["CIDependencyAuth"].map { obj -> CIDependencyAuth in
            guard let dict = obj as? [String: Any] else {
                throw ValidationError("fishy-joes.yaml value for key `CIDependencyAuth` is not a [String: String] dictionary")
            }
            guard let token = dict["token"] as? String else {
                throw ValidationError("fishy-joes.yaml value for key `CIDependencyAuth.token` is missing or not a String")
            }
            return CIDependencyAuth(user: dict["user"] as? String, token: token)
        }
        let packageRegistries = try configDictionary["packageRegistries"].map { obj -> PackageRegistries in
            guard let dict = obj as? [String: Any] else {
                throw ValidationError("fishy-joes.yaml value for key `packageRegistry` is not a dictionary")
            }
            let pythonIndexName = dict["pythonIndexName"] as? String
            return PackageRegistries(pythonIndexName: pythonIndexName)
        }

        return ProjectConfig(
            module: module,
            publishRepository: publishRepository,
            packagePath: packagePath,
            tagPrefix: tagPrefix ?? "",
            requiredModules: requiredModules ?? [],
            extraDynamicLibraries: extraDynamicLibraries ?? [],
            excludeSources: excludeSources ?? [],
            publishedManifestEnvironment: publishedManifestEnvironment ?? [:],
            additionalSources: additionalSources ?? [],
            ciPreCheckoutHook: ciPreCheckoutHook,
            ciPreBuildHook: ciPreBuildHook,
            ciPostBuildHook: ciPostBuildHook,
            ciEnableSPMCache: ciEnableSPMCache,
            flexibleVersions: flexibleVersions,
            sourceryOverride: sourceryOverride,
            ciRunners: ciRunners,
            packageRegistries: packageRegistries,
            ciSkipPullRequestBranchPrefix: ciSkipPullRequestBranchPrefix,
            ciDependencyAuth: ciDependencyAuth
        )
    }
}

extension ProjectConfig.SourceryOverride: Codable {
    enum CodingKeys: CodingKey {
        case local, remote
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let path = try container.decodeIfPresent(String?.self, forKey: .local) {
            self = .local(path)
        } else if let remote = try container.decodeIfPresent(String.self, forKey: .remote) {
            self = .remote(remote)
        } else {
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: container.codingPath, debugDescription: "Expected key 'local' or 'remote'"))
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .local(let path):
            try container.encode(path, forKey: .local)
        case .remote(let remote):
            try container.encode(remote, forKey: .remote)
        }
    }
}
