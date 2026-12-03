public enum PythonNamingConventions {
    /// Name of the python package, as it appears in pyproject.toml and the index
    public static func moduleDistributionName(swift name: String) -> String {
        name
            .replacingOccurrences(of: "_", with: "-")
            .replacingOccurrences(of: ".", with: "-")
            .lowercased()
    }

    /// Name of the python package, as it is imported by python code
    public static func moduleImportName(swift name: String) -> String {
        name
            .replacingOccurrences(of: "-", with: "_")
            .replacingOccurrences(of: ".", with: "_")
            .lowercased()
    }

    /// The python namespace that lives next to a type and holds nested classes (and more for enums).
    /// For example:
    ///  - The swift type "OuterType" would have the python type "OuterType" and namespace "outer_type"
    ///  - The swift type "OuterType.InnerType" would have the python type "outer_type.InnerType" and namespace "outer_type.inner_type"
    /// Extra mangling will occur if resulting namespace conflicts with original type or python builtin
    public static func namespaceFor(typeName: String) -> String {
        var result = snakify(typeName)
        // Namespace must be different from type name for python to work correctly.
        if result == typeName {
            result += "_"
        }
        return PythonClass.deforbidify(result, localVar: true)
    }

    /// Splits a swift qualified name into a namespaced python name
    public static func splitIntoNamespaces(_ name: String) -> (namespaces: [String], name: String) {
        let parts = name.split(separator: ".").map(String.init)
        return (parts.dropLast().map(namespaceFor(typeName:)), PythonClass.deforbidify(parts.last!, localVar: true))
    }

    /// Generate an import line like `from .name.spaced import the_type_implementation as _name_spaced_the_type_impl`
    static func importImplemenationModule(
        for pythonType: PythonType
    ) -> (importLine: String, localName: String) {
        let implImportPath = "." + pythonType.static.namespaces.joined(separator: ".")
        let localName = "_\(pythonType.static.name().replacingOccurrences(of: ".", with: "_"))_impl"
        let importLine = "from \(implImportPath) import _\(snakify(pythonType.static.baseName))_implementation as \(localName)"
        return (importLine, localName)
    }
}
