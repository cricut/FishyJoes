import SourceryDataModel

struct TranslatedStruct: TranslatedType {
    let sourceType: BetterType
    let nodeName: String
    let kotlinName: String
    var containedNamedTypes: [TranslatedType] { [self] }
    let kotlinPackage: String?
    let iotaCTypes = IotaCTypes.hostRef
    let cSharpType: CSharpClass.CSType
    let dartType: DartClass.DartType
    let pythonType: PythonType
    let storedVariables: [Field]
    let computedVariables: [Field]
    let methods: [Method]
    let documentation: [String]
    let jniType: JNIType
    let isInhabited: Bool
    let definingModule: Module
    let conformances: Set<BetterType>
    let hashable: Bool

    init(context: FishyJoesContext, type: SourceryType) {
        guard let exportAnnotation = type.exportAnnotation else {
            fatalErr("c symbol not specified")
        }
        guard type.kind == .struct else { fatalErr("not a struct") }

        self.sourceType = BetterType(named: type, context: context)
        self.nodeName = exportAnnotation.name
        self.kotlinName = exportAnnotation.name
        self.kotlinPackage = context.module.kotlinPackage
        self.cSharpType = .named(package: context.module.cSharpNamespace, name: exportAnnotation.cSharpName ?? exportAnnotation.name)
        self.dartType = .named(package: context.module.dartNamespace, name: context.dartTranslator.fakeNamespace(exportAnnotation.name))
        self.pythonType = .class(module: context.module.pythonPackageName, qualifiedName: exportAnnotation.pythonName ?? exportAnnotation.name)
        self.jniType = .object(context.kotlinTranslator.javaClassName(nodeName, in: context))

        self.storedVariables = type.storedVariables.compactMap { Field($0, inType: type, context: context) }
        self.computedVariables = Field.fields(type: type, context: context)

        self.methods = Method.methods(type: type, context: context)
        self.documentation = type.documentation
        self.isInhabited = context.isTypeInhabited(type)
        self.definingModule = context.module

        self.conformances = Set(type.implements.map(\.better))
        self.hashable = type.hashable
    }

    func definitionFragments(in context: FishyJoesContext) -> [SourceFragment] {
        [
            nodeDefinitionFragment(in: context),
            jniDefinitionFragment(in: context),
            iotaDefinitionFragment(in: context),
        ]
    }

    func nodeDefinitionFragment(in context: FishyJoesContext) -> SourceFragment {
        let fragment = context.swiftFragment(
            "NodeInterface/\(sourceType.name)+node.swift",
            additionalImports: [
                "Foundation",
                "FishyJoesNodeRuntime",
                "\(context.module.name)_CommonInterface"
            ]
        )

        fragment.outputBlock("extension \(sourceType.name): FishyJoesNodeRuntime.NodeMutator {") {
            fragment.output("public typealias SwiftType = Self")
            fragment.outputBlock("public static func fromNode(_ value: NAPI.Value, env: NAPI.Env) throws -> Self {") {
                fragment.outputBlock("Self(") {
                    for (index, storedVar) in storedVariables.enumerated() {
                        let resolved = context.resolve(type: storedVar.type)
                        let last = index == storedVariables.count - 1
                        fragment.outputBlock("\(storedVar.name): try { () -> \(resolved.sourceType.name) in", closeWith: last ? "}()" : "}(),") {
                            fragment.output("let fieldValue = try env.getNamedProperty(value, \"\(storedVar.name)\")")
                            fragment.output("return try \(resolved.converterType.name).fromNode(fieldValue, env: env)")
                        }
                    }
                }
            }

            fragment.outputBlock("public static func toNode(_ value: Self, env: NAPI.Env) throws -> NAPI.Value {") {
                fragment.output(#"let constructor = try NodeClass.constructor(for: "\#(nodeName)", module: "\#(context.module)", env: env)"#)
                fragment.outputBlock("let args: [NAPI.Value] = [") {
                    for storedVar in storedVariables {
                        let resolved = context.resolve(type: storedVar.type)
                        fragment.output("try \(resolved.converterType.name).toNode(value.\(storedVar.name), env: env),")
                    }
                }
                fragment.output("return try env.newInstance(constructor, args)")
            }

            fragment.outputBlock("public static func mutateNode(_ value: Self, this: NAPI.Value, env: NAPI.Env) throws {") {
                for storedVar in storedVariables {
                    guard storedVar.isMutable else { continue }
                    let resolved = context.resolve(type: storedVar.type)
                    fragment.output("try env.setNamedProperty(this, \"\(storedVar.name)\", \(resolved.converterType.name).toNode(value.\(storedVar.name), env: env))")
                }
            }

            fragment.output("@available(*, deprecated, message: \"Not actually deprecated, but this silences warnings because it may refer to deprecated methods\")")
            fragment.outputBlock("public static func nodeSetup(env: NAPI.Env, module: NAPI.Value) throws {") {
                // fragment.output("print(\"setting up \(sourceType.name)\")")

                fragment.outputBlock("let nodeClass = try NodeClass(") {
                    fragment.output("env: env,")
                    fragment.output(#"module: "\#(context.module)","#)
                    fragment.output(#"name: "\#(nodeName)","#)
                    fragment.outputBlock("properties: [", closeWith: "],") {
                        context.nodeTranslator.outputProperties(methods: methods, context: context, fragment: fragment, converterName: converterType.name)
                        context.nodeTranslator.outputProperties(computedVariables: computedVariables, context: context, fragment: fragment, converterName: converterType.name)

                        for storedVar in storedVariables {
                            // Limitation in wasm implementation of napi_create_class doesn't allow constructors to assign to non-mutable property.
                            // let mutable = storedVar.isPubliclyWritable
                            let mutable = true
                            fragment.output("(name: \"\(storedVar.name)\", .stored(mutable: \(mutable)), isStatic: \(storedVar.isStatic)),")
                        }
                    }
                    fragment.outputBlock("constructor: { env, info in", closeWith: "}") {
                        fragment.outputBlock("callbackBody(env, info, name: \"\(nodeName)_constructor\", expectedArgumentCount: \(storedVariables.count)) { env in", closeWith: "}") {
                            fragment.output("let this = try env.this()")
                            for (index, storedVar) in storedVariables.enumerated() {
                                fragment.output("try env.env.setNamedProperty(this, \"\(storedVar.name)\", env.argument(at: \(index)))")
                            }
                            fragment.output("return this")
                        }
                    }
                }
                fragment.outputBlock("try mergeDefinitionInto(") {
                    fragment.output("env: env,")
                    fragment.output("module: module,")
                    fragment.output("path: \"\(nodeName)\",")
                    fragment.output("nodeClass: nodeClass.constructor.value(env: env)")
                }
            }
        }

        let nodeConformances = Set(exportedConformances(in: context).map { $0.nodeType})
        context.tsAnnotations.add(class: .init(
            documentation: documentation,
            name: nodeName,
            implements: nodeConformances,
            constructor: .visible(
                storedVariables.map {
                    (
                        name: $0.name,
                        type: context.resolve(type: $0.type).nodeType
                    )
                }
            ),
            fields:
                storedVariables.compactMap { context.ts(field: $0, useNativeName: true) } +
            computedVariables.compactMap { context.ts(field: $0, useNativeName: false) },
            methods: methods.compactMap { context.ts(method: $0) }
        ))

        return fragment
    }

    func jniDefinitionFragment(in context: FishyJoesContext) -> SourceFragment {
        let fragment = context.swiftFragment(
            "JavaInterface/\(sourceType.name)+java-type.swift",
            additionalImports: ["Foundation", "FishyJoesJavaRuntime"]
        )

        let className = context.kotlinTranslator.javaClassName(kotlinName, in: context)
        fragment.outputBlock("extension \(sourceType.name): FishyJoesJavaRuntime.JavaMutator {") {
            fragment.output("public typealias SwiftType = Self")
            fragment.output("public typealias CType = jobject?")
            fragment.blankLine()

            fragment.output("public static var javaClass: jclass?")
            for storedVar in storedVariables {
                fragment.output("private static var _java_\(storedVar.name)_id: jfieldID!")
            }
            fragment.output("private static var _constructorMethodID: jmethodID!")

            fragment.outputBlock("public static func fromJava(_ value: jobject?, env: Env) throws -> Self {") {
                fragment.outputBlock("Self(") {
                    for (index, storedVar) in storedVariables.enumerated() {
                        let resolved = context.resolve(type: storedVar.type)
                        let last = index == storedVariables.count - 1
                        let fieldCType = resolved.jniType.valueType
                        fragment.outputBlock("\(storedVar.name): try \(resolved.converterType.name).fromJava(", closeWith: last ? ")" : "),") {
                            fragment.output("env.Get\(fieldCType)Field(value, Self._java_\(storedVar.name)_id),")
                            fragment.output("env: env")
                        }
                    }
                }
            }

            fragment.outputBlock("public static func toJava(_ value: Self, env: Env) throws -> jobject? {") {
                fragment.outputBlock("try env.NewObject(") {
                    let args = [
                        "Self.javaClass",
                        "Self._constructorMethodID",
                    ] + storedVariables.map { storedVar in
                        let resolved = context.resolve(type: storedVar.type)
                        return "JVALUE.from(\(resolved.converterType.name).toJava(value.\(storedVar.name), env: env))"
                    }
                    fragment.outputMap(args, separator: ",") { $0 }
                }
            }

            fragment.outputBlock("public static func javaSetup(env: Env) throws {") {
                fragment.output("guard javaClass == nil else { return }")
                fragment.output("javaClass = try env.globalRef(env.FindClass(\"\(className)\"))")
                var constructorDescriptor = ""
                for storedVar in storedVariables {
                    let resolved = context.resolve(type: storedVar.type)
                    fragment.output("_java_\(storedVar.name)_id = try env.GetFieldID(javaClass, \"\(storedVar.name)\", \"\(resolved.jniType.asSignature)\")")
                    constructorDescriptor += resolved.jniType.asSignature
                }
                fragment.output("_constructorMethodID = try env.GetMethodID(javaClass, \"<init>\", \"(\(constructorDescriptor))V\")")
            }

            fragment.outputBlock("public static func mutateJava<R>(_ this: jobject?, env: Env, body: (inout Self) throws -> R) throws -> R {") {
                fragment.output("var mutatingSelf = try fromJava(this, env: env)")
                fragment.output("let result = try body(&mutatingSelf)")
                for storedVar in storedVariables {
                    let resolved = context.resolve(type: storedVar.type)
                    let fieldCType = resolved.jniType.valueType
                    fragment.outputBlock("try env.Set\(fieldCType)Field(") {
                        fragment.output("this, Self._java_\(storedVar.name)_id,")
                        fragment.output("\(resolved.converterType.name).toJava(mutatingSelf.\(storedVar.name), env: env)")
                    }
                }
                fragment.output("return result")
            }

            fragment.outputBlock("public static func mutateJava<R>(_ this: jobject?, env: inout Env, body: (inout Self, inout Env) async throws -> R) async throws -> R {") {
                fragment.output("var mutatingSelf = try fromJava(this, env: env)")
                fragment.output("let result = try await body(&mutatingSelf, &env)")
                for storedVar in storedVariables {
                    let resolved = context.resolve(type: storedVar.type)
                    let fieldCType = resolved.jniType.valueType
                    fragment.outputBlock("try env.Set\(fieldCType)Field(") {
                        fragment.output("this, Self._java_\(storedVar.name)_id,")
                        fragment.output("\(resolved.converterType.name).toJava(mutatingSelf.\(storedVar.name), env: env)")
                    }
                }
                fragment.output("return result")
            }
        }

        var fieldsAndMethods =
            computedVariables.compactMap { context.kotlin(field: $0, useNativeName: false) } +
            methods.compactMap { context.kotlin(method: $0) }

        let generateMethodsForEmptyStruct = storedVariables.isEmpty

        if generateMethodsForEmptyStruct {
            fieldsAndMethods.append(
                .method(
                    KotlinClass.Method(
                        documentation: [],
                        isStatic: false,
                        isSuspend: false,
                        isOverride: true,
                        isDefaultImplementation: false,
                        name: "equals",
                        parameters: [
                            (labelComment: nil, name: "other", type: .optional(.named(package: nil, name: "Any")), defaultValue: nil)
                        ],
                        compatibilityOrder: [],
                        returnType: .named(package: nil, name: "kotlin.Boolean"),
                        deprecation: nil,
                        body: "other is \(kotlinName)"
                    )
                )
            )

            fieldsAndMethods.append(
                .method(
                    KotlinClass.Method(
                        documentation: [],
                        isStatic: false,
                        isSuspend: false,
                        isOverride: true,
                        isDefaultImplementation: false,
                        name: "hashCode",
                        parameters: [],
                        compatibilityOrder: [],
                        returnType: .named(package: nil, name: "kotlin.Int"),
                        deprecation: nil,
                        body: "(\(kotlinName)::class.java.name).hashCode()"
                    )
                )
            )

            fieldsAndMethods.append(
                .method(
                    KotlinClass.Method(
                        documentation: [],
                        isStatic: false,
                        isSuspend: false,
                        isOverride: true,
                        isDefaultImplementation: false,
                        name: "toString",
                        parameters: [],
                        compatibilityOrder: [],
                        returnType: .named(package: nil, name: "kotlin.String"),
                        deprecation: nil,
                        body: "\"\(kotlinName)()\""
                    )
                )
            )

            fieldsAndMethods.append(
                .method(
                    KotlinClass.Method(
                        documentation: [],
                        isStatic: false,
                        isSuspend: false,
                        isOverride: false,
                        isDefaultImplementation: false,
                        name: "copy",
                        parameters: [],
                        compatibilityOrder: [],
                        returnType: .void,
                        deprecation: nil,
                        body: "\(kotlinName)()"
                    )
                )
            )
        }

        let (fields, methods) = KotlinClass.separate(fieldsAndMethods: fieldsAndMethods)

        context.add(
            kotlinClass: KotlinProductClass(
                module: context.module,
                documentation: documentation,
                name: kotlinName,
                // storedVariables go into constructor. Export annotation can specify .exportMethod instead of .export, but this is only valid for computed properties, so throw an error if a storedVariable has an .exportMethod annotation (handled in the context.kotlin(field:useNativeName) method).
                constructor: .`public`(
                    fields: storedVariables.compactMap {
                        switch context.kotlin(field: $0, useNativeName: true) {
                        case .method: fatalErr("Can't export a stored variable as a method")
                        case .variable(let field): return field
                        case nil: return nil
                        }
                    },
                    arguments: []
                ),
                fields: fields,
                methods: methods,
                conformances: Set(exportedConformances(in: context).map { $0.kotlinType })
            ).conforming(to: exportedConformances(in: context), context: context)
        )

        return fragment
    }

    func cSharpSetupTypeAliases(in context: FishyJoesContext) -> [String] {
        var lines: [String] = []
        let created = cSharpType.pInvokeCreatedName
        lines += created.returnMark
        lines.append("delegate \(created.name) _\(converterType.genericBaseName.mangledName)Constructor(")
        for storedVar in storedVariables {
            let resolved = context.resolve(type: storedVar.type)
            lines.append("    \(resolved.cSharpType.pInvokeConsumedName) \(CSharpClass.deforbidify(storedVar.name)),")
        }
        lines.append("    out CreatedRef exn")
        lines.append(");")
        for storedVar in storedVariables {
            let resolved = context.resolve(type: storedVar.type)
            let commonName = "_\(converterType.genericBaseName.mangledName)_\(storedVar.name)"
            let created = resolved.cSharpType.pInvokeCreatedName
            lines += created.returnMark
            lines.append("delegate \(created.name) \(commonName)Getter(\(cSharpType.pInvokeUnownedName) obj, out CreatedRef exn);")
            if storedVar.isMutable {
                lines.append("delegate void \(commonName)Setter(\(cSharpType.pInvokeUnownedName) obj, \(resolved.cSharpType.pInvokeConsumedName) newValue, out CreatedRef exn);")
            }
        }
        return lines
    }

    func cSharpSetupParameters(in context: FishyJoesContext) -> [ForeignSetupParameter<String>] {
        let constructorType = "_\(converterType.genericBaseName.mangledName)Constructor"
        let constructorArgs = storedVariables.map { storedVar in
            let resolved = context.resolve(type: storedVar.type)
            return "\(resolved.cSharpType.pInvokeConsumedName) \(CSharpClass.deforbidify(storedVar.name)), "
        }.joined()
        return [
            .value(
                name: "constructor",
                type: constructorType
            ) { fragment in
                fragment.outputBlock("bag<\(constructorType)>((\(constructorArgs)out CreatedRef exn) => Catching(out exn, () => {", closeWith: "})),") {
                    fragment.outputBlock("return new CreatedRef(new \(cSharpType.name)(", closeWith: "));") {
                        fragment.outputMap(storedVariables, separator: ",") { storedVar in
                            let resolved = context.resolve(type: storedVar.type)
                            if resolved.cSharpType.isObject {
                                return "\(CSharpClass.deforbidify(storedVar.name)).Consume<\(resolved.cSharpType.name)>()"
                            } else {
                                return CSharpClass.deforbidify(storedVar.name)
                            }
                        }
                    }
                }
            },
            // ("constructorMethod: @escaping \(converterType.name)._ConstructorMethod,")
        ] + storedVariables.flatMap { storedVar -> [ForeignSetupParameter] in
            let resolved = context.resolve(type: storedVar.type)
            let commonName = "_\(converterType.genericBaseName.mangledName)_\(storedVar.name)"
            let getType = "\(commonName)Getter"
            let setType = "\(commonName)Setter"
            return [
                .value(
                    name: "get_\(storedVar.name)",
                    type: getType
                ) { fragment in
                    fragment.outputBlock("bag<\(getType)>((\(cSharpType.pInvokeUnownedName) obj, out CreatedRef exn) => Catching(out exn, () =>", closeWith: ")),") {
                        let grab = "obj.Peek<\(cSharpType.name)>().\(CSharpClass.deforbidify(upperCaseFirst(storedVar.name)))"
                        if resolved.cSharpType.isObject {
                            fragment.output("new CreatedRef(\(grab))")
                        } else {
                            fragment.output("\(grab)")
                        }
                    }
                }
            ] + (
                storedVar.isMutable ? [
                    .value(
                        name: "set_\(storedVar.name)",
                        type: setType
                    ) { fragment in
                        fragment.outputBlock("bag<\(setType)>((\(cSharpType.pInvokeUnownedName) obj, \(resolved.cSharpType.pInvokeConsumedName) newValue, out CreatedRef exn) => Catching(out exn, () => {", closeWith: "})),") {
                            fragment.output("obj.Peek<\(cSharpType.name)>().\(CSharpClass.deforbidify(upperCaseFirst(storedVar.name))) = ", newLineTerminated: false)
                            fragment.output(resolved.cSharpType.isObject ? "newValue.Consume<\(resolved.cSharpType.name)>();" : "newValue;")
                        }
                    },
                ] : []
            )
        }
    }

    func dartSetupTypeAliases(in context: FishyJoesContext) -> [String] {
        var lines: [String] = []
        lines.append("typedef _\(converterType.genericBaseName.mangledName)Constructor = \(dartType.ffiCreatedName) Function(")
        for storedVar in storedVariables {
            let resolved = context.resolve(type: storedVar.type)
            lines.append("    \(resolved.dartType.ffiConsumedTag) \(storedVar.name),")
        }
        lines.append("    OutCreatedRef exn")
        lines.append(");")
        for storedVar in storedVariables {
            let resolved = context.resolve(type: storedVar.type)
            let commonName = "_\(converterType.genericBaseName.mangledName)_\(storedVar.name)"
            lines.append("typedef \(commonName)Getter = \(resolved.dartType.ffiCreatedTag) Function(\(dartType.ffiUnownedTag) obj, OutCreatedRef exn);")
            if storedVar.isMutable {
                lines.append("typedef \(commonName)Setter = ffi.Void Function(\(dartType.ffiUnownedTag) obj, \(resolved.dartType.ffiConsumedTag) newValue, OutCreatedRef exn);")
            }
        }
        return lines
    }

    func dartSetupParameters(in context: FishyJoesContext) -> [ForeignSetupParameter<DartClass.DartType>] {
        let constructorType = "_\(converterType.genericBaseName.mangledName)Constructor"
        var setupParams = [ForeignSetupParameter<DartClass.DartType>]()

        setupParams.append(
            .value(
                name: "constructor",
                type: .named(package: nil, name: "ffi.Pointer<ffi.NativeFunction<\(constructorType)>>")
            ) { fragment in
                fragment.output("ffi.Pointer.fromFunction(\(dartType.name()).ffi_constructor),")
            }
        )

        setupParams.append(
            contentsOf:
                storedVariables.flatMap { storedVar -> [ForeignSetupParameter<DartClass.DartType>] in
                    let resolved = context.resolve(type: storedVar.type)
                    let commonName = "_\(converterType.genericBaseName.mangledName)_\(storedVar.name)"
                    let getType = "\(commonName)Getter"
                    let setType = "\(commonName)Setter"
                    var returnVals = [ForeignSetupParameter<DartClass.DartType>]()
                    returnVals.append(
                        .value(
                            name: "get_\(storedVar.name)",
                            type: .named(package: nil, name: "ffi.Pointer<ffi.NativeFunction<\(getType)>>")
                        ) { fragment in
                            let defaultValue = resolved.dartType.defaultReturnValue.map { ", \($0)" } ?? ""
                            fragment.output("ffi.Pointer.fromFunction(\(dartType.name()).ffi_get_\(storedVar.name)\(defaultValue)),")
                        }
                    )
                    if storedVar.isMutable {
                        returnVals.append(
                            .value(
                                name: "set_\(storedVar.name)",
                                type: .named(package: nil, name: "ffi.Pointer<ffi.NativeFunction<\(setType)>>")
                            ) { fragment in
                                fragment.output("ffi.Pointer.fromFunction(\(dartType.name()).ffi_set_\(storedVar.name)),")
                            }
                        )
                    }
                    return returnVals
                }
        )

        return setupParams
    }

    func pythonSetupParameters(in context: FishyJoesContext) -> [ForeignSetupParameter<PythonType>] {
        var setupParams = [ForeignSetupParameter<PythonType>]()

        let (importLine, implLocalName) = PythonNamingConventions.importImplemenationModule(for: pythonType)

        setupParams.append(
            .value(
                name: "constructor",
                type: .callable(
                    args: storedVariables.map {
                        context.resolve(type: $0.type).pythonType.static.ffiConsumedType
                    } + [.outCreatedHostRef],
                    return: .createdHostRef
                )
            ) { fragment in
                context.addHeader(to: fragment, importLine)
                fragment.output("\(implLocalName).ffi_constructor,")
            }
        )

        for storedVar in storedVariables {
            let staticType = context.resolve(type: storedVar.type).pythonType.static
            let pyName = PythonClass.deforbidify(snakify(storedVar.name), localVar: false)
            setupParams.append(
                .value(
                    name: "get_\(pyName)",
                    type: .callable(args: [.unownedHostRef, .outCreatedHostRef], return: staticType.ffiCreatedType)
                ) { fragment in
                    fragment.output("\(implLocalName).ffi_get_\(pyName),")
                }
            )
            if storedVar.isMutable {
                setupParams.append(
                    .value(
                        name: "set_\(storedVar.name)",
                        type: .callable(args: [.unownedHostRef, staticType.ffiConsumedType, .outCreatedHostRef], return: .none)
                    ) { fragment in
                        fragment.output("\(implLocalName).ffi_set_\(pyName),")
                    }
                )
            }
        }

        return setupParams
    }


    func iotaDefinitionFragment(in context: FishyJoesContext) -> SourceFragment {
        let fragment = context.swiftFragment(
            "IotaInterface/\(sourceType.name)+iota-type.swift",
            additionalImports: ["Foundation", "FishyJoesIotaRuntime"]
        )

        var setupMethods = [
            (
                name: "constructor",
                args: storedVariables.map { storedVar in
                    let resolved = context.resolve(type: storedVar.type)
                    return (
                        name: storedVar.name,
                        swiftType: "\(resolved.converterType.name).CType",
                        cType: resolved.iotaCTypes.consumed
                    )
                } + [
                    (name: "outExn", swiftType: "OutHostException", cType: "created_host_ref *")
                ],
                swiftReturnType: "HostObject",
                cReturnType: "created_host_ref"
            )
        ]
        for storedVar in storedVariables {
            let resolved = context.resolve(type: storedVar.type)
            // let getterTypedefName = "\(mangledName)_GetFn_\(upperCaseFirst(storedVar.name))"
            // let setterTypedefName = "\(mangledName)_SetFn_\(upperCaseFirst(storedVar.name))"
            setupMethods.append(
                (
                    name: "\(storedVar.name)Getter",
                    args: [
                        (name: "obj", swiftType: "HostObject", cType: "unowned_host_ref"),
                        (name: "outExn", swiftType: "OutHostException", cType: "created_host_ref *"),
                    ],
                    swiftReturnType: "\(resolved.converterType.name).CType",
                    cReturnType: resolved.iotaCTypes.created
                )
            )
            if storedVar.isMutable {
                setupMethods.append(
                    (
                        name: "\(storedVar.name)Setter",
                        args: [
                            (name: "obj", swiftType: "HostObject", cType: "unowned_host_ref"),
                            (name: "newValue", swiftType: "\(resolved.converterType.name).CType", cType: resolved.iotaCTypes.consumed),
                            (name: "outExn", swiftType: "OutHostException", cType: "created_host_ref *"),
                        ],
                        swiftReturnType: "Void",
                        cReturnType: "void"
                    )
                )
            }
        }

        var cInterfaceArgs: [(name: String, type: String)] = []
        var typedefs: [String] = []
        for method in setupMethods {
            let typedefName = "\(sourceType.name)_\(method.name)Fn".mangled
            let params = method.args.map { "\($0.cType) \($0.name)" }
            typedefs.append("typedef \(method.cReturnType) (*\(typedefName))(\(params.joined(separator: ", ")));")
            cInterfaceArgs.append((name: method.name, type: typedefName));
        }
        context.iotaTranslator.declareCInterface(
            preludeLines: typedefs,
            name: iotaSetupName,
            args: [("envRef", "fishyjoes_env")] + cInterfaceArgs + [("outExn", "created_host_ref *")],
            returnType: "void"
        )

        fragment.output("@_cdecl(\"\(iotaSetupName)\")")
        fragment.outputBlock("public func \(iotaSetupName)(", newLineTerminated: false) {
            fragment.output("envRef: EnvRef,")
            for method in setupMethods {
                fragment.output("\(method.name): @escaping \(sourceType.name)._\(upperCaseFirst(method.name))Fn,")
            }
            fragment.output("_ exn: OutHostException")
        }
        fragment.outputBlock(" {") {
            fragment.output("let env = Env(envRef)")
            fragment.output("if \(converterType.name)._constructor.isInitialized(env) { return }")
            fragment.output("\(converterType.name)._constructor[env] = constructor")
            for storedVar in storedVariables {
                fragment.output("\(converterType.name)._\(storedVar.name)Getter[env] = \(storedVar.name)Getter")
                if storedVar.isMutable {
                    fragment.output("\(converterType.name)._\(storedVar.name)Setter[env] = \(storedVar.name)Setter")
                }
            }
        }
        fragment.blankLine()

        fragment.outputBlock("extension \(converterType.name): FishyJoesIotaRuntime.IotaMutator {") {
            for method in setupMethods {
                fragment.outputBlock("public typealias _\(upperCaseFirst(method.name))Fn = @convention(c) (", closeWith: ") -> \(method.swiftReturnType)") {
                    fragment.outputMap(method.args, separator: ",") { $0.swiftType }
                }
                fragment.output("fileprivate static let _\(method.name) = Env.CallbackMap<_\(upperCaseFirst(method.name))Fn>()")
            }
            fragment.blankLine()

            fragment.outputBlock("public static func peekIota(_ value: HostObject, env: Env) throws -> Self {") {
                fragment.outputBlock("Self(") {
                    for (index, storedVar) in storedVariables.enumerated() {
                        let resolved = context.resolve(type: storedVar.type)
                        let last = index == storedVariables.count - 1
                        fragment.outputBlock("\(storedVar.name): try \(resolved.converterType.name).consumeIota(", closeWith: last ? ")" : "),") {
                            fragment.output("try env.check { exn in _\(storedVar.name)Getter[env](value, exn) },")
                            fragment.output("env: env")
                        }
                    }
                }
            }
            fragment.blankLine()

            fragment.outputBlock("public static func toIota(_ value: Self, env: Env) throws -> HostObject {") {
                fragment.outputBlock("try env.check { exn in", closeWith: "}") {
                    fragment.outputBlock("_constructor[env](") {
                        for storedVar in storedVariables {
                            let resolved = context.resolve(type: storedVar.type)
                            fragment.output("try \(resolved.converterType.name).toIota(value.\(storedVar.name), env: env),")
                        }
                        fragment.output("exn")
                    }
                }
            }
            fragment.blankLine()

            fragment.outputBlock("public static func mutateIota(_ this: HostObject, to value: Self, env: Env) throws {") {
                for storedVar in storedVariables {
                    let resolved = context.resolve(type: storedVar.type)
                    if storedVar.isMutable {
                        fragment.outputBlock("try env.check { exn in _\(storedVar.name)Setter[env](", closeWith: ")}") {
                            fragment.output("this,")
                            fragment.output("try \(resolved.converterType.name).toIota(value.\(storedVar.name), env: env),")
                            fragment.output("exn")
                        }
                    }
                }
            }
        }

        registerDartClass(context: context)
        registerCSharpClass(context: context)
        registerPythonClass(context: context)

        return fragment
    }

    func registerCSharpClass(context: FishyJoesContext) {
        var fieldsAndMethods =
            computedVariables.flatMap { context.cSharp(field: $0, of: self, useNativeName: false) } +
            methods.compactMap { context.cSharp(method: $0, of: self) }

        let storedFields: [CSharpClass.Variable] = storedVariables.compactMap {
            let outFields = context.cSharp(field: $0, of: self, useNativeName: true)
            let storedFields = outFields.compactMap { outField in
                if case .variable(let field) = outField {
                    return field
                } else {
                    fieldsAndMethods.append(outField)
                    return nil
                }
            }
            guard storedFields.count == 1 else {
                fatalErr("Can't export stored variable `\(self.sourceType.name).\($0.name)`. Possibly marked asMethod?")
            }
            return storedFields[0]
        }

        let (productFields, productMethods) = CSharpClass.separate(fieldsAndMethods: fieldsAndMethods)

        context.add(
            cSharpClass: CSharpProductClass(
                module: context.module,
                documentation: documentation,
                name: cSharpType.name,
                constructor: .`public`(fields: storedFields),
                fields: productFields,
                methods: productMethods,
                conformances: Set(exportedConformances(in: context).map { $0.cSharpType })
            )
        )
    }

    func registerDartClass(context: FishyJoesContext) {
        let (fields, methods) = DartClass.separate(
            fieldsAndMethods:
                computedVariables.compactMap {
                    context.dart(field: $0, of: self, useNativeName: false)
                } + methods.compactMap {
                    context.dart(method: $0, of: self)
                }
        )

        context.add(
            dartClass: DartProductClass(
                module: context.module,
                documentation: documentation,
                name: dartType.name(),
                constructor: .`public`(
                    fields: storedVariables.compactMap {
                        switch context.dart(field: $0, of: self, useNativeName: true) {
                        case .method: fatalErr("Can't export a stored variable `\(self.sourceType.name).\($0.name)` as a method")
                        case .variable(let field): return field
                        case nil: return nil
                        }
                    }
                ),
                fields: fields,
                methods: methods,
                conformances: Set(exportedConformances(in: context).map { $0.dartType })
            )
        )
    }

    func registerPythonClass(context: FishyJoesContext) {
        var fieldsAndMethods = computedVariables.compactMap {
            context.python(field: $0, of: self, useNativeName: false)
        } + methods.compactMap {
            context.python(method: $0, of: self)
        }

        let storedVarNames = storedVariables.map { storedVar in
            PythonClass.deforbidify(snakify(storedVar.name), localVar: false)
        }

        fieldsAndMethods.append(
            .method(
                PythonClass.Method(
                    documentation: [],
                    isStatic: false,
                    isOverride: false,
                    name: "__eq__",
                    mangledName: "__eq__",
                    parameters: [.init(labelComment: nil, name: "other", type: .object, defaultValue: nil)],
                    returnType: .bool,
                    deprecation: nil,
                    implementationKind: .explicitBody(
                        lines: [
                            "if self is other: return True",
                            "return isinstance(other, \(pythonType.static.baseName)) and \\",
                        ] + storedVarNames.map {
                            "    self.\($0) == other.\($0) and \\"
                        } + [
                            // TODO: bookeeping to avoid inserting the last "and"
                            "    True",
                        ]
                    )
                )
            )
        )

        if hashable {
            var hashTuple = storedVarNames.map { "self.\($0)" }.joined(separator: ", ")
            if storedVarNames.count == 1 {
                hashTuple.append(",")
            }
            fieldsAndMethods.append(
                .method(
                    PythonClass.Method(
                        documentation: [],
                        isStatic: false,
                        isOverride: false,
                        name: "__hash__",
                        mangledName: "__hash__",
                        parameters: [],
                        returnType: .int,
                        deprecation: nil,
                        implementationKind: .explicitBody(lines: ["return hash((\(hashTuple)))"])
                    )
                )
            )
        }

        let (fields, methods) = PythonClass.separate(fieldsAndMethods: fieldsAndMethods)

        context.add(
            pythonClass: PythonProductClass(
                module: context.module,
                documentation: documentation,
                namespaces: pythonType.static.namespaces,
                qualifiedName: pythonType.static.name(),
                mangledName: sourceType.name.mangled,
                constructor: .`public`(
                    fields: storedVariables.compactMap {
                        switch context.python(field: $0, of: self, useNativeName: true) {
                        case .method: fatalErr("Can't export a stored variable `\(self.sourceType.name).\($0.name)` as a method")
                        case .variable(let field): return field
                        case nil: return nil
                        }
                    }
                ),
                fields: fields,
                methods: methods
            ).conforming(to: exportedConformances(in: context), context: context)
        )
    }
}
