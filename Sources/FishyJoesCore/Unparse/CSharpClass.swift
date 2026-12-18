import Foundation

class CSharpClass: NestedClass {
    indirect enum CSType: Hashable, Codable {
        case unit
        case primitive(String)
        case named(package: String?, name: String)
        case optional(CSType)
    }

    enum MethodOrVariable {
        case method(Method)
        case variable(Variable)
    }

    struct Method {
        let documentation: [String]
        let isStatic: Bool
        let isOverride: Bool
        let name: String
        let mangledName: String
        let parameters: [(labelComment: String?, name: String, type: CSType, defaultValue: String?)]
        let returnType: CSType
        let deprecation: Deprecation?
        let body: [String]?
    }

    struct Variable: Equatable {
        let documentation: [String]
        let isStatic: Bool
        let isOverride: Bool
        let isMutable: Bool
        let isPubliclyWritable: Bool
        var asMethod: Bool
        let name: String
        let mangledName: String
        let type: CSType
        let deprecation: Deprecation?
        let isDefaultImplementation: Bool
    }

    let module: Module
    let documentation: [String]
    let name: String
    var innerClasses: [CSharpClass] = []
    let fields: [Variable]
    let methods: [Method]
    let conformances: Set<CSType>

    init(
        module: Module,
        documentation: [String],
        name: String,
        fields: [Variable],
        methods: [Method],
        conformances: Set<CSType>
    ) {
        self.name = name
        self.documentation = documentation
        self.module = module
        self.fields = fields
        self.methods = methods
        self.conformances = conformances
    }

    func output(to fragment: SourceFragment) {
        fatalErr("This method must be overridden and call `outputInner`")
    }

    func outputInner(to fragment: SourceFragment) {
        innerClasses.forEach { inner in
            fragment.blankLine()
            inner.output(to: fragment)
        }
    }

    func fragments(context: FishyJoesContext) -> [SourceFragment] {
        let fragment = context.cSharpFragment("\(unqualifiedName).cs")

        fragment.outputBlock("namespace \(module.cSharpNamespace) {") {
            output(to: fragment)
        }
        return [fragment]
    }

    func document(_ documentation: [String], fragment: SourceFragment) {
        guard !documentation.isEmpty else { return }
        fragment.output("/// <summary>")
        for line in documentation {
            if line.hasPrefix("<!--") && line.hasSuffix("-->") {
                fragment.output("/// \(line)")
            } else {
                let escaped = line
                    .replacingOccurrences(of: "&", with: "&amp;")
                    .replacingOccurrences(of: "<", with: "&lt;")
                    .replacingOccurrences(of: ">", with: "&gt;")
                    .replacingOccurrences(of: "\"", with: "&quot;")
                fragment.output("/// <para>\(escaped)</para>")
            }
        }
        fragment.output("/// </summary>")
    }

    var unqualifiedName: String {
        String(name.split(separator: ".").last!)
    }

    func memberIdentifier(_ name: String) -> String {
        let identifier = CSharpClass.deforbidify(name)
        let nestedTypeNames = Set(innerClasses.map(\.unqualifiedName))
        if nestedTypeNames.contains(identifier) {
            // Renaming automatically (e.g. appending "_") would make the generated
            // interface unstable: adding a nested type could silently rename an
            // unrelated member. Make the conflict the library author's decision.
            var errorHandle = FileHandle.standardError
            print(
                """
                    WARNING: C# member '\(identifier)' of '\(name)' conflicts with nested type
                        '\(identifier)' in \(self.name). Export the member or the type under a
                        different C# name, e.g. /// <!-- FishyJoes.export(\(name), cSharp: SomeOtherName) -->
                    """,
                to: &errorHandle
            )
        }
        return identifier
    }

    func output(field: Variable, to fragment: SourceFragment) {
        document(field.documentation, fragment: fragment)
        let propertyName = memberIdentifier(field.name)
        let getterMethodName = memberIdentifier("Get\(field.name)")
        let setterMethodName = memberIdentifier("Set\(field.name)")
        let selfFormal = field.isStatic ? "" : "\(CSType.object.pInvokeUnownedName) self, "
        let selfArg = field.isStatic ? "" : "thisHandle.ptr, "
        let getterName = field.isDefaultImplementation ? "__iota__default_\(field.mangledName)" : "__iota_get_\(field.mangledName)"

        func outputGetterBody() {
            if !field.isStatic {
                fragment.output("using var thisHandle = new GCRef(this);")
            }
            fragment.outputBlock("return Check((out CreatedRef exn) =>", closeWith: ");") {
                if field.type.isObject {
                    fragment.output("\(getterName)(Loader.env, \(selfArg)out exn).Consume<\(field.type.name)>()")
                } else {
                    fragment.output("\(getterName)(Loader.env, \(selfArg)out exn)")
                }
            }
        }

        func outputSetterBody() {
            if !field.isStatic {
                fragment.output("using var thisHandle = new GCRef(this);")
            }
            let valueValue: String
            if field.type.isObject {
                fragment.output("using var valueHandle = new GCRef(value);")
                valueValue = "valueHandle.ptr"
            } else {
                valueValue = "value"
            }
            fragment.outputBlock("Check((out CreatedRef exn) =>", closeWith: ");") {
                fragment.output("__iota_set_\(field.mangledName)(Loader.env, \(selfArg)\(valueValue), out exn)")
            }
        }

        func outputAttributes() {
            if let deprecation = field.deprecation {
                fragment.output("[Obsolete(\"\(deprecation.quotedMessage)\")]")
            }
        }

        if field.asMethod {
            outputAttributes()
            fragment.output("public \(field.isOverride ? "override " : "")\(field.isStatic ? "static " : "")", newLineTerminated: false)
            fragment.outputBlock("\(field.type.name) \(getterMethodName)() {") {
                outputGetterBody()
            }
            if field.isPubliclyWritable {
                outputAttributes()
                fragment.output("public \(field.isOverride ? "override " : "")\(field.isStatic ? "static " : "")", newLineTerminated: false)
                fragment.outputBlock("void \(setterMethodName)(\(field.type.name) value) {") {
                    outputSetterBody()
                }
            }
        } else {
            outputAttributes()
            fragment.output("public \(field.isOverride ? "override " : "")\(field.isStatic ? "static " : "")", newLineTerminated: false)
            fragment.outputBlock("\(field.type.name) \(propertyName) {") {
                fragment.outputBlock("get {") {
                    outputGetterBody()
                }
                if field.isPubliclyWritable {
                    fragment.outputBlock("set {") {
                        if field.isPubliclyWritable {
                            outputSetterBody()
                        }
                    }
                }
            }
        }

        fragment.blankLine()
        fragment.output(module.dllImportMark)
        let created = field.type.pInvokeCreatedName
        created.outputReturnMark(to: fragment)
        fragment.output("private static extern \(created.name) \(getterName)(IntPtr envRef, \(selfFormal)out CreatedRef exn);")
        if field.isPubliclyWritable {
            fragment.blankLine()
            fragment.output(module.dllImportMark)
            fragment.output("private static extern void __iota_set_\(field.mangledName)(IntPtr envRef, \(selfFormal)\(field.type.pInvokeUnownedName) value, out CreatedRef exn);")
        }
        fragment.blankLine()
    }

    func output(method: Method, to fragment: SourceFragment) {
        if !method.name.hasPrefix("_") {
            let memberName = memberIdentifier(method.name)
            document(method.documentation, fragment: fragment)
            if let deprecation = method.deprecation {
                fragment.output("[Obsolete(\"\(deprecation.quotedMessage)\")]")
            }
            fragment.output("public \(method.isOverride ? "override " : "")\(method.isStatic ? "static " : "")", newLineTerminated: false)
            let returnTypeName = method.returnType == .unit ? "void" : method.returnType.name
            fragment.outputBlock("\(returnTypeName) \(memberName)(", newLineTerminated: false) {
                // put all optional parameters at the end, or C# gets unhappy
                let requiredParams = method.parameters.filter { $0.defaultValue == nil }
                let optionalParams = method.parameters.filter { $0.defaultValue != nil }
                let parameters = requiredParams + optionalParams

                fragment.outputMap(parameters, separator: ",") { parameter in
                    let labelComment = parameter.labelComment.map { "/* \($0) */ " } ?? ""
                    let defaultValue = parameter.defaultValue.map { " = \($0)" } ?? ""
                    return "\(parameter.type.name) \(labelComment)\(CSharpClass.deforbidify(parameter.name))\(defaultValue)"
                }
            }
            fragment.outputBlock(" {") {
                if let body = method.body {
                    body.forEach { fragment.output($0) }
                } else {
                    var paramStrings: [String] = ["Loader.env"]
                    if !method.isStatic {
                        fragment.output("using var _thisHandle = new GCRef(this);")
                        paramStrings.append("_thisHandle.ptr")
                    }
                    // Keep the parameters in original order here, because the swift-side expects them in that order
                    for param in method.parameters {
                        if param.type.isObject {
                            fragment.output("using var _\(param.name)Handle = new GCRef(\(CSharpClass.deforbidify(param.name)));")
                            paramStrings.append("_\(param.name)Handle.ptr")
                        } else {
                            paramStrings.append("\(CSharpClass.deforbidify(param.name))")
                        }
                    }
                    paramStrings.append("out _exn")

                    let body = "Check((out CreatedRef _exn) => __iota_\(method.mangledName)(\(paramStrings.joined(separator: ", "))))"
                    if method.returnType.isObject {
                        fragment.output("return \(body).Consume<\(method.returnType.name)>();")
                    } else if method.returnType == .unit {
                        fragment.output("\(body);")
                    } else {
                        fragment.output("return \(body);")
                    }
                }
            }
        }
        if method.body == nil {
            fragment.blankLine()
            fragment.output(module.dllImportMark)
            let created = method.returnType.pInvokeCreatedName
            created.outputReturnMark(to: fragment)
            fragment.outputBlock("private static extern \(created.name) __iota_\(method.mangledName)(", closeWith: ");") {
                fragment.output("IntPtr envRef,")
                if !method.isStatic {
                    fragment.output("\(CSType.object.pInvokeUnownedName) self,")
                }
                for parameter in method.parameters {
                    fragment.output("\(parameter.type.pInvokeUnownedName) \(CSharpClass.deforbidify(parameter.name)),")
                }
                fragment.output("out CreatedRef exn")
            }
        }
        fragment.blankLine()
    }
}

extension CSharpClass.CSType: Equatable, CustomStringConvertible {
    static var object: Self {
        return .named(package: nil, name: "object")
    }

    static func task(_ output: CSharpClass.CSType) -> CSharpClass.CSType {
        .named(
            package: "System.Threading.Tasks",
            name: "Task\(output == .unit ? "" : "<\(output.name)>")"
        )
    }

    var description: String {
        "FIXME: You should not use this, you should use one of the representations below. \(name)"
    }

    var name: String {
        switch self {
        case .unit: return "System.ValueTuple"
        case let .named(.none, name): return name
        case let .named(.some(package), name): return "\(package).\(name)"
        case let .primitive(name): return name
        case let .optional(wrapped): return "\(wrapped.name)?"
        }
    }

    var unqualifiedName: String {
        switch self {
        case .unit: return "ValueTuple"
        case let .named(_, name): return name
        case let .primitive(name): return name
        case let .optional(wrapped): return "\(wrapped.name)?"
        }
    }

    static let bool: CSharpClass.CSType = .primitive("bool")

    /// A CSharp type with an optional annotation specifying how it should be marshalled through the FFI.
    /// Currently only Bool uses this customization
    struct MarshalledType: CustomStringConvertible {
        let name: String
        let marshalAsType: String?

        /// Annotation for marking an FFI function that returns this type
        var returnMark: [String] {
            if let marshalType = marshalAsType {
                return ["[return: MarshalAs(\(marshalType))]"]
            } else {
                return []
            }
        }

        /// Output the annotation for marking an FFI function that returns this type to fragment
        func outputReturnMark(to fragment: SourceFragment) {
            returnMark.forEach { fragment.output($0) }
        }

        var description: String {
            if let marshalType = marshalAsType {
                return "[MarshalAs(\(marshalType))] \(name)"
            } else {
                return name
            }
        }

        var asRefArg: String {
            if let marshalType = marshalAsType {
                return "[MarshalAs(\(marshalType))] ref \(name)"
            } else {
                return "ref \(name)"
            }
        }
    }

    var pInvokeConsumedName: MarshalledType {
        if self == .unit {
            return MarshalledType(name: "void", marshalAsType: nil)
        } else if self == .bool {
            return MarshalledType(name: name, marshalAsType: "UnmanagedType.I1")
        } else if isObject {
            return MarshalledType(name: "ConsumedRef", marshalAsType: nil)
        } else {
            return MarshalledType(name: name, marshalAsType: nil)
        }
    }

    var pInvokeCreatedName: MarshalledType {
        if self == .unit {
            return MarshalledType(name: "void", marshalAsType: nil)
        } else if self == .bool {
            return MarshalledType(name: name, marshalAsType: "UnmanagedType.I1")
        } else if isObject {
            return MarshalledType(name: "CreatedRef", marshalAsType: nil)
        } else {
            return MarshalledType(name: name, marshalAsType: nil)
        }
    }

    var pInvokeUnownedName: MarshalledType {
        if self == .unit {
            return MarshalledType(name: "void", marshalAsType: nil)
        } else if self == .bool {
            return MarshalledType(name: name, marshalAsType: "UnmanagedType.I1")
        } else if isObject {
            return MarshalledType(name: "UnownedRef", marshalAsType: nil)
        } else {
            return MarshalledType(name: name, marshalAsType: nil)
        }
    }

    var package: String? {
        switch self {
        case .named(let package, _):
            return package
        default:
            return nil
        }
    }

    var isObject: Bool {
        switch self {
        case .named, .optional: return true
        default: return false
        }
    }
}

class CSharpProductClass: CSharpClass {
    struct Typealias {
        let name: String
        let value: CSType
    }

    enum Constructor: Equatable {
        case `public`(fields: [Variable])
        case reference
    }

    let constructor: Constructor

    init(
        module: Module,
        documentation: [String],
        name: String,
        constructor: Constructor,
        fields: [Variable],
        methods: [Method],
        conformances: Set<CSType>
    ) {
        self.constructor = constructor
        super.init(
            module: module,
            documentation: documentation,
            name: name,
            fields: fields,
            methods: methods,
            conformances: conformances
        )
    }

    override func output(to fragment: SourceFragment) {
        document(documentation, fragment: fragment)

        switch constructor {
        case .reference:
            fragment.output("public class \(unqualifiedName) : SwiftReference", newLineTerminated: false)
            if !conformances.isEmpty {
                fragment.output(", \(Array(conformances.map { $0.name }).sorted(by: < ).joined(separator: ", "))", newLineTerminated: false)
            }
        case .public:
            fragment.output("public record \(unqualifiedName)", newLineTerminated: false)
            if !conformances.isEmpty {
                fragment.output(": \(Array(conformances.map { $0.name }).sorted(by: < ).joined(separator: ", "))", newLineTerminated: false)
            }
        }
        fragment.outputBlock(" {") {
            switch constructor {
            case .reference:
                fragment.output("internal \(unqualifiedName)(ConsumedRef reference): base(reference) {}")
            case .public(let fields):
                for field in fields {
                    fragment.output("public \(field.type.name) \(memberIdentifier(field.name)) { get; \(field.isPubliclyWritable ? "set;" : "internal set;") }")
                }
                fragment.blankLine()

                fragment.outputBlock("public \(unqualifiedName)(", newLineTerminated: false) {
                    fragment.outputMap(fields, separator: ",") { field in
                        "\(field.type.name) \(CSharpClass.deforbidify(field.name))"
                    }
                }
                fragment.outputBlock(" {") {
                    for field in fields {
                        fragment.output("this.\(memberIdentifier(field.name)) = \(CSharpClass.deforbidify(field.name));")
                    }
                }
            }
            fragment.blankLine()

            fields.forEach { output(field: $0, to: fragment) }
            methods.forEach { output(method: $0, to: fragment) }
            fragment.blankLine()

            outputInner(to: fragment)

            fragment.output("static \(unqualifiedName)() { _TypeSetup._ensureLoaded(); }")
        }
    }
}

class CSharpEnumClass: CSharpClass {
    let cases: [Case]

    struct Case {
        let documentation: [String]
        let name: String
        let values: [(name: String, type: CSType)]
    }

    init(
        module: Module,
        documentation: [String],
        name: String,
        cases: [Case],
        fields: [Variable],
        methods: [Method],
        conformances: Set<CSType>
    ) {
        self.cases = cases
        super.init(
            module: module,
            documentation: documentation,
            name: name,
            fields: fields,
            methods: methods,
            conformances: conformances
        )
    }

    override func output(to fragment: SourceFragment) {
        document(documentation, fragment: fragment)
        fragment.outputBlock("public record \(unqualifiedName) {") {
            fragment.output("private \(unqualifiedName)() {}")
            fragment.blankLine()

            for enumCase in cases {
                document(enumCase.documentation, fragment: fragment)
                fragment.output("public sealed record \(enumCase.name)", newLineTerminated: false)
                if !enumCase.values.isEmpty {
                    fragment.outputBlock("(", newLineTerminated: false) {
                        fragment.outputMap(enumCase.values, separator: ",") { value in
                            "\(value.type.name) \(value.name)"
                        }
                    }
                }
                fragment.output(" : \(unqualifiedName);")
                fragment.blankLine()
            }
            fields.forEach { output(field: $0, to: fragment) }
            methods.forEach { output(method: $0, to: fragment) }

            outputInner(to: fragment)

            fragment.output("static \(unqualifiedName)() { _TypeSetup._ensureLoaded(); }")
        }
    }
}

extension CSharpClass {
    static func separate(fieldsAndMethods: [CSharpClass.MethodOrVariable]) -> ([CSharpClass.Variable], [CSharpClass.Method]) {
        let fields: [Variable] = fieldsAndMethods.compactMap {
            guard case let .variable(field) = $0 else {
                return nil
            }
            return field
        }
        let methods: [Method] = fieldsAndMethods.compactMap {
            guard case let .method(method) = $0 else {
                return nil
            }
            return method
        }
        return (fields, methods)
    }
}

extension CSharpClass {
    private static var forbiddenVarNames: Set<String> = [
        "String",
        "string",
        "base",
        "class",
    ]

    static func deforbidify(_ name: String) -> String {
        let unescapedName = name.unescapedSwiftIdentifier
        return forbiddenVarNames.contains(unescapedName) ? "_\(unescapedName)" : unescapedName
    }
}
