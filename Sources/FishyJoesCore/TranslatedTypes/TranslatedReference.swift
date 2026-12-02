import SourceryDataModel

struct TranslatedReference: TranslatedType {
    let sourceType: BetterType
    let nodeName: String
    let definingTSNamespace: String?
    let kotlinName: String
    var containedNamedTypes: [TranslatedType] { [self] }
    let kotlinPackage: String?
    let iotaCTypes = IotaCTypes.hostRef
    let cSharpType: CSharpClass.CSType
    let dartType: DartClass.DartType
    let pythonType: PythonType
    let methods: [Method]
    let computedVariables: [Field]
    let documentation: [String]
    let className: String
    let jniType: JNIType
    let equatable: Bool
    let hashable: Bool
    let isInhabited: Bool
    let definingModule: Module
    let conformances: Set<BetterType>

    init(context: FishyJoesContext, type: SourceryType) {
        guard let exportAnnotation = type.exportAnnotation else {
            fatalErr("c symbol not specified")
        }
        let typeName = exportAnnotation.name

        self.sourceType = BetterType(named: type, context: context)
        self.nodeName = typeName
        self.definingTSNamespace = context.module.name
        self.kotlinName = typeName
        self.kotlinPackage = context.module.kotlinPackage
        self.cSharpType = .named(package: context.module.cSharpNamespace, name: exportAnnotation.cSharpName ?? exportAnnotation.name)
        self.dartType = .named(package: context.module.dartNamespace, name: context.dartTranslator.fakeNamespace(exportAnnotation.name))
        self.pythonType = .class(module: context.module.pythonPackageName, qualifiedName: exportAnnotation.pythonName ?? exportAnnotation.name)
        self.methods = Method.methods(type: type, context: context)
        self.computedVariables = Field.fields(type: type, context: context)
        self.documentation = type.documentation
        self.className = context.kotlinTranslator.javaClassName(kotlinName, in: context)
        self.jniType = .object(className)
        self.equatable = type.equatable
        self.hashable = type.hashable
        self.isInhabited = context.isTypeInhabited(type)
        self.definingModule = context.module

        self.conformances = Set(type.implements.map(\.better))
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

        fragment.outputBlock("extension \(sourceType.name): FishyJoesNodeRuntime.NodeConverter {") {
            fragment.outputBlock("public static func fromNode(_ value: NAPI.Value, env: NAPI.Env) throws -> \(sourceType.name) {") {
                fragment.outputBlock("guard let nonNilPointer = try env.unwrap(value) else {") {
                    fragment.output("throw JSException(message: \"expected \(sourceType.name), got nil\")")
                }
                fragment.output("return try Box<\(sourceType.name)>.takeUnretainedOpaque(nonNilPointer).value")
            }
            fragment.blankLine()

            fragment.outputBlock("public static func toNode(_ value: \(sourceType.name), env: NAPI.Env) throws -> NAPI.Value {") {
                guard isInhabited else {
                    fragment.output("// Uninhabited")
                    return
                }
                fragment.output(#"let constructor = try FishyJoesNodeRuntime.NodeClass.constructor(for: "\#(nodeName)", module: "\#(context.module)", env: env)"#)
                fragment.output("let arg = try FishyJoesNodeRuntime.Box(value).retainedExternal(env: env)")
                fragment.output("return try env.newInstance(constructor, [arg])")
            }
            fragment.blankLine()

            fragment.outputBlock("public static func mutateNode(_ value: \(sourceType.name), this: NAPI.Value, env: NAPI.Env) throws {") {
                guard isInhabited else {
                    fragment.output("// Uninhabited")
                    return
                }
                fragment.outputBlock("guard let pointer = try env.unwrap(this) else {") {
                    fragment.output("throw JSException(message: \"expected \(sourceType.name), got nil\")")
                }
                fragment.output("try Box<\(sourceType.name)>.takeUnretainedOpaque(pointer).value = value")
            }
            fragment.blankLine()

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
                        if !isInhabited {
                            fragment.output("// Uninhabited type")
                        } else {
                            fragment.outputBlock("(") {
                                fragment.output(#"name: "toString","#)
                                fragment.outputBlock(".method { env, info in", closeWith: "},") {
                                    fragment.outputBlock(#"FishyJoesNodeRuntime.callbackBody(env, info, name: "toString", expectedArgumentCount: 0, hasNamedOptions: false) { env in"#, closeWith: "}") {
                                        fragment.outputBlock("let result = try Swift.String.toNode(") {
                                            fragment.output("\"\\(env.this(converter: \(converterType.name).self))\",")
                                            fragment.output("env: env.env")
                                        }
                                        fragment.output("return result")
                                    }
                                }
                                fragment.output("isStatic: false")
                            }
                        }
                    }
                    fragment.outputBlock("constructor: { env, info in", closeWith: "}") {
                        fragment.outputBlock("FishyJoesNodeRuntime.callbackBody(env, info, name: \"\(nodeName)_constructor\", expectedArgumentCount: 1) { env in", closeWith: "}") {
                            fragment.output("try FishyJoesNodeRuntime.Box<\(sourceType.name)>.construct(env: env)")
                        }
                    }
                }
                fragment.outputBlock("try FishyJoesNodeRuntime.mergeDefinitionInto(") {
                    fragment.output("env: env,")
                    fragment.output("module: module,")
                    fragment.output("path: \"\(nodeName)\",")
                    fragment.output("nodeClass: nodeClass.constructor.value(env: env)")
                }
            }
        }

        let nodeConformances = Set(exportedConformances(in: context).map { $0.nodeType})
        context.tsAnnotations.add(class:
            .init(
                documentation: documentation,
                name: nodeName,
                implements: nodeConformances,
                constructor: .hidden,
                fields: computedVariables.compactMap { context.ts(field: $0) },
                methods: methods.compactMap { context.ts(method: $0) }
            )
        )

        return fragment
    }

    func jniDefinitionFragment(in context: FishyJoesContext) -> SourceFragment {
        let fragment = context.swiftFragment(
            "JavaInterface/\(sourceType.name)+java-type.swift",
            additionalImports: ["Foundation", "FishyJoesJavaRuntime"]
        )

        fragment.outputBlock("extension \(sourceType.name): FishyJoesJavaRuntime.JavaMutator {") {
            fragment.output("public static var javaClass: jclass?")
            fragment.output("private static var _constructorMethodID: jmethodID!")

            fragment.outputBlock("public static func fromJava(_ value: jobject?, env: Env) throws -> \(sourceType.name) {") {
                fragment.output("try Box<\(sourceType.name)>.fromJava(value, env: env).value")
            }

            fragment.outputBlock("public static func toJava(_ value: \(sourceType.name), env: Env) throws -> jobject? {") {
                if !isInhabited {
                    fragment.output("// Uninhabited type")
                } else {
                    fragment.output("let ptr = JVALUE.from(pointer: Box(value).retainedOpaque())")
                    fragment.output("return try env.NewObject(javaClass, _constructorMethodID, ptr)")
                }
            }

            fragment.outputBlock("public static func mutateJava<R>(_ this: jobject?, env: inout Env, body: (inout \(sourceType.name), inout Env) async throws -> R) async throws -> R {") {
                fragment.output("try await body(&Box<\(sourceType.name)>.fromJava(this, env: env).value, &env)")
            }

            fragment.outputBlock("public static func javaSetup(env: Env) throws {") {
                fragment.output("guard javaClass == nil else { return }")
                fragment.output("try AnyBox.javaSetup(env: env)")
                fragment.output("javaClass = try env.globalRef(env.FindClass(\"\(className)\"))")
                fragment.output("_constructorMethodID = try env.GetMethodID(javaClass, \"<init>\", \"(J)V\")")
            }

            fragment.outputBlock("public static func mutateJava<R>(_ this: jobject?, env: Env, body: (inout \(sourceType.name)) throws -> R) throws -> R {") {
                fragment.output("try body(&Box<\(sourceType.name)>.fromJava(this, env: env).value)")
            }

            if equatable != hashable {
                fatalErr("Type \(sourceType.name) must implement either none or both of Equatable and Hashable")
            }

            if equatable {
                fragment.outputBlock("static let _javaEquals: @convention(c)(", newLineTerminated: false) {
                    fragment.output("UnsafeMutablePointer<JNIEnv?>,")
                    fragment.output("jobject?,")
                    fragment.output("jobject?,")
                    fragment.output("jobject?")
                }
                fragment.outputBlock(" -> Bool.CType = { _javaEnv, _, lhs, rhs in", closeWith: "}") {
                    fragment.outputBlock("FishyJoesJavaRuntime.callbackBody(_javaEnv) { _javaEnv in", closeWith: "}") {
                        fragment.outputBlock("return try Bool.toJava(") {
                            fragment.output("\(sourceType.name).fromJava(lhs, env: _javaEnv) == \(sourceType.name).fromJava(rhs, env: _javaEnv),")
                            fragment.output("env: _javaEnv")
                        }
                    }
                }
            }
            if hashable {
                fragment.outputBlock("static let _javaHash: @convention(c)(", newLineTerminated: false) {
                    fragment.output("UnsafeMutablePointer<JNIEnv?>,")
                    fragment.output("jobject?")
                }
                fragment.outputBlock(" -> Int32.CType = { _javaEnv, _javaThis in", closeWith: "}") {
                    fragment.outputBlock("FishyJoesJavaRuntime.callbackBody(_javaEnv) { _javaEnv in", closeWith: "}") {
                        fragment.outputBlock("return try Int32.toJava(") {
                            fragment.output("Int32(truncatingIfNeeded: \(sourceType.name).fromJava(_javaThis, env: _javaEnv).hashValue),")
                            fragment.output("env: _javaEnv")
                        }
                    }
                }
            }
        }

        if equatable {
            context.kotlinTranslator.allMethods[sourceType.name, default: []].insert(
                .init(
                    javaName: "__jni_swiftEquals",
                    signature: "(\(jniType.asSignature)\(jniType.asSignature))Z",
                    cName: "\(sourceType.name)._javaEquals",
                    isProtocolDefault: false
                )
            )
        }
        if hashable {
            context.kotlinTranslator.allMethods[sourceType.name, default: []].insert(
                .init(
                    javaName: "__jni_hashCode",
                    signature: "()I",
                    cName: "\(sourceType.name)._javaHash",
                    isProtocolDefault: false
                )
            )
        }

        var fieldsAndMethods =
            computedVariables.compactMap { context.kotlin(field: $0, useNativeName: false) } +
            methods.compactMap { context.kotlin(method: $0) }

        if equatable {
            fieldsAndMethods.append(
                .method(
                    KotlinClass.Method(
                        documentation: [],
                        isStatic: true,
                        isSuspend: false,
                        isOverride: false,
                        isDefaultImplementation: false,
                        name: "swiftEquals",
                        parameters: [
                            (labelComment: nil, name: "lhs", type: kotlinType, defaultValue: nil),
                            (labelComment: nil, name: "rhs", type: kotlinType, defaultValue: nil),
                        ],
                        compatibilityOrder: [],
                        returnType: .named(package: nil, name: "Boolean"),
                        deprecation: nil,
                        body: nil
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
                        name: "equals",
                        parameters: [
                            (labelComment: nil, name: "other", type: .optional(.named(package: nil, name: "Any")), defaultValue: nil),
                        ],
                        compatibilityOrder: [],
                        returnType: .named(package: nil, name: "Boolean"),
                        deprecation: nil,
                        body: "(other is \(kotlinType.kotlinType)) && __jni_swiftEquals(this, other)"
                    )
                )
            )
        }
        if hashable {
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
                        returnType: .named(package: nil, name: "Int"),
                        deprecation: nil,
                        body: nil
                    )
                )
            )
        }

        let (fields, methods) = KotlinClass.separate(fieldsAndMethods: fieldsAndMethods)
        let product = KotlinProductClass(
            module: context.module,
            documentation: documentation,
            name: kotlinName,
            constructor: .reference,
            fields: fields,
            methods: methods,
            conformances: [KotlinClass.KType.named(package: "com.cricut.fishyjoes.runtime", name: "SwiftReference(_swiftReference)")]
        ).conforming(to: exportedConformances(in: context), context: context)
        context.add(kotlinClass: product)

        return fragment
    }

    func cSharpSetupParameters(in context: FishyJoesContext) -> [ForeignSetupParameter<String>] {
        [
            .value(
                name: "constructorMethod",
                type: "SwiftReference.ConstructorDelegate"
            ) { fragment in
                fragment.outputBlock("bag<SwiftReference.ConstructorDelegate>((ConsumedRef ptr, out CreatedRef exn) => Catching(out exn, () => {", closeWith: "})),") {
                    fragment.output("return new CreatedRef(new \(cSharpType.name)(ptr));")
                }
            },
        ]
    }

    func iotaDefinitionFragment(in context: FishyJoesContext) -> SourceFragment {
        let fragment = context.swiftFragment(
            "IotaInterface/\(sourceType.name)+iota-type.swift",
            additionalImports: ["Foundation", "FishyJoesIotaRuntime"]
        )

        context.iotaTranslator.declareCInterface(
            name: iotaSetupName,
            args: [
                (name: "envRef", type: "fishyjoes_env"),
                (name: "constructor", type: "FishyJoes_ReferenceConstructorFn"),
                (name: "outExn", type: "created_host_ref *"),
            ],
            returnType: "void"
        )
        fragment.output("@_cdecl(\"\(iotaSetupName)\")")
        fragment.outputBlock("public func \(iotaSetupName)(", newLineTerminated: false) {
            fragment.output("envRef: EnvRef,")
            fragment.output("constructorMethod: @escaping @convention(c) (UnsafeMutableRawPointer, _ exn: OutHostException) -> HostObject,")
            fragment.output("_ exn: OutHostException")
        }
        fragment.outputBlock(" {") {
            fragment.output("let env = Env(envRef)")
            fragment.output("if \(converterType.name)._constructorMethod.isInitialized(env) { return }")
            fragment.output("\(converterType.name)._constructorMethod[env] = constructorMethod")
        }
        fragment.blankLine()

        fragment.outputBlock("extension \(converterType.name): FishyJoesIotaRuntime.IotaReferenceMutator {") {
            fragment.output("fileprivate static var _constructorMethod = Env.CallbackMap<(UnsafeMutableRawPointer, _ exn: OutHostException) -> HostObject>()")
            fragment.blankLine()

            fragment.outputBlock("public static func peekIota(_ value: HostObject, env: Env) throws -> \(sourceType.name) {") {
                fragment.output("try Box<\(sourceType.name)>.peekIota(value, env: env).value")
            }
            fragment.blankLine()

            fragment.outputBlock("public static func toIota(_ value: \(sourceType.name), env: Env) throws -> HostObject {") {
                if !isInhabited {
                    fragment.output("// Uninhabited type")
                } else {
                    fragment.output("let ptr = Box(value).retainedOpaque()")
                    fragment.output("return try env.check { exn in _constructorMethod[env](ptr, exn) }")
                }
            }
            fragment.blankLine()
        }

        if equatable != hashable {
            fatalErr("Type \(sourceType.name) must implement either none or both of Equatable and Hashable")
        }

        if equatable {
            let equalsName = "__iota_\(sourceType.name.mangled)_equals"
            context.iotaTranslator.declareCInterface(
                name: equalsName,
                args: [
                    (name: "envRef", type: "fishyjoes_env"),
                    (name: "lhs", type: "unowned_host_ref"),
                    (name: "rhs", type: "unowned_host_ref"),
                    (name: "outExn", type: "created_host_ref *"),
                ],
                returnType: "uint8_t"
            )
            fragment.output("@_cdecl(\"\(equalsName)\")")
            fragment.outputBlock("public func \(sourceType.name.mangled)_iotaEquals(envRef: EnvRef, lhs: HostObject, rhs: HostObject, exn: OutHostException) -> Bool.CType {") {
                fragment.output("let env = Env(envRef)")
                fragment.outputBlock("return env.catching(to: exn) {") {
                    fragment.outputBlock("try Bool.toIota(") {
                        fragment.output("\(sourceType.name).peekIota(lhs, env: env) == \(sourceType.name).peekIota(rhs, env: env),")
                        fragment.output("env: env")
                    }
                }
            }
        }
        if hashable {
            let hashName = "__iota_get_\(sourceType.name.mangled)_hash"
            context.iotaTranslator.declareCInterface(
                name: hashName,
                args: [
                    (name: "envRef", type: "fishyjoes_env"),
                    (name: "this", type: "unowned_host_ref"),
                    (name: "outExn", type: "created_host_ref *"),
                ],
                returnType: "int32_t"
            )
            fragment.output("@_cdecl(\"\(hashName)\")")
            fragment.outputBlock("public func \(sourceType.name.mangled)_iotaHash(envRef: EnvRef, this: HostObject, exn: OutHostException) -> Int32.CType {") {
                fragment.output("let env = Env(envRef)")
                fragment.outputBlock("return env.catching(to: exn) {") {
                    fragment.outputBlock("try Int32.toIota(") {
                        fragment.output("Int32(truncatingIfNeeded: \(sourceType.name).peekIota(this, env: env).hashValue),")
                        fragment.output("env: env")
                    }
                }
            }
        }

        registerDartClass(in: context)
        registerCSharpClass(in: context)
        registerPythonClass(in: context)

        return fragment
    }

    func registerCSharpClass(in context: FishyJoesContext) {
        var fieldsAndMethods =
            computedVariables.flatMap { context.cSharp(field: $0, of: self, useNativeName: false) } +
            methods.compactMap { context.cSharp(method: $0, of: self) }

        if equatable {
            fieldsAndMethods.append(
                .method(
                    CSharpClass.Method(
                        documentation: [],
                        isStatic: false,
                        isOverride: true,
                        name: "Equals",
                        mangledName: "",
                        parameters: [
                            (labelComment: nil, name: "other", type: .optional(.named(package: nil, name: "object")), defaultValue: nil),
                        ],
                        returnType: .primitive("bool"),
                        deprecation: nil,
                        body: [
                            "if (other as \(cSharpType.name) == null) { return false; }",
                            "using var thisHandle = new GCRef(this);",
                            "using var otherHandle = new GCRef(other as \(cSharpType.name));",
                            "return Check((out CreatedRef exn) => __iota_\(sourceType.name.mangled)_equals(Loader.env, thisHandle.ptr, otherHandle.ptr, out exn));",
                        ]
                    )
                )
            )
            fieldsAndMethods.append(
                .method(
                    CSharpClass.Method(
                        documentation: [],
                        isStatic: true,
                        isOverride: false,
                        name: "_equals",
                        mangledName: "\(sourceType.name.mangled)_equals",
                        parameters: [
                            (labelComment: nil, name: "lhs", type: cSharpType, nil),
                            (labelComment: nil, name: "rhs", type: .optional(cSharpType), nil),
                        ],
                        returnType: .primitive("bool"),
                        deprecation: nil,
                        body: nil
                    )
                )
            )
        }
        if hashable {
            fieldsAndMethods.append(
                .method(
                    CSharpClass.Method(
                        documentation: [],
                        isStatic: false,
                        isOverride: true,
                        name: "GetHashCode",
                        mangledName: "get_\(sourceType.name.mangled)_hash",
                        parameters: [],
                        returnType: .primitive("int"),
                        deprecation: nil,
                        body: nil
                    )
                )
            )
        }

        let (productFields, productMethods) = CSharpClass.separate(fieldsAndMethods: fieldsAndMethods)

        let product = CSharpProductClass(
            module: context.module,
            documentation: documentation,
            name: cSharpType.name,
            constructor: .reference,
            fields: productFields,
            methods: productMethods,
            conformances: Set(exportedConformances(in: context).map { $0.cSharpType})
        )
        context.add(cSharpClass: product)
    }

    func registerDartClass(in context: FishyJoesContext) {
        var fieldsAndMethods =
        computedVariables.compactMap {
            context.dart(field: $0, of: self, useNativeName: false)
        } +
        methods.compactMap {
            context.dart(method: $0, of: self)
        }

        if equatable {
            fieldsAndMethods.append(
                .method(
                    DartClass.Method(
                        documentation: [],
                        isStatic: false,
                        name: "operator ==",
                        mangledName: "",
                        parameters: [
                            (labelComment: nil, name: "other", type: .named(package: nil, name: "Object"), defaultValue: nil),
                        ],
                        returnType: .primitive("bool", ffiName: "Bool"),
                        deprecation: nil,
                        body: [
                            "identical(other, this) ||",
                            "(other is \(dartType.name()) &&",
                            "    GCRef.using(this, (thisHandle) =>",
                            "        GCRef.using(other, (otherHandle) =>",
                            "            check((exn) => f__iota_\(sourceType.name.mangled)_equals(Loader.shared.env, thisHandle.ptr, otherHandle.ptr, exn)))))",
                        ],
                        isDefaultImplementation: false
                    )
                )
            )
            fieldsAndMethods.append(
                .method(
                    DartClass.Method(
                        documentation: [],
                        isStatic: true,
                        name: "_equals",
                        mangledName: "\(sourceType.name.mangled)_equals",
                        parameters: [
                            (labelComment: nil, name: "lhs", type: dartType, nil),
                            (labelComment: nil, name: "rhs", type: .optional(dartType), nil),
                        ],
                        returnType: .primitive("bool", ffiName: "Bool"),
                        deprecation: nil,
                        body: nil,
                        isDefaultImplementation: false
                    )
                )
            )
        }
        if hashable {
            fieldsAndMethods.append(
                .variable(
                    DartClass.Variable(
                        documentation: [],
                        isStatic: false,
                        isMutable: false,
                        isPubliclyWritable: false,
                        asMethod: false,
                        name: "hashCode",
                        mangledName: "\(sourceType.name.mangled)_hash",
                        type: .primitive("int", ffiName: "Int"),
                        deprecation: nil,
                        isDefaultImplementation: false
                    )
                )
            )
        }

        let (fields, methods) = DartClass.separate(fieldsAndMethods: fieldsAndMethods)
        let dartProduct = DartProductClass(
            module: context.module,
            documentation: documentation,
            name: dartType.name(),
            constructor: .reference,
            fields: fields,
            methods: methods,
            conformances: Set(exportedConformances(in: context).map { $0.dartType})
        )
        context.add(dartClass: dartProduct)
    }

    func dartSetupParameters(in context: FishyJoesContext) -> [ForeignSetupParameter<DartClass.DartType>] {
        [
            .value(
                name: "constructorMethod",
                type: .named(
                    package: "ffi",
                    name: "Pointer",
                    genericArgs: [
                        .named(
                            package: "ffi",
                            name: "NativeFunction",
                            genericArgs: [
                                .function(
                                    args: [.named(package: "ffi", name: "Pointer"), .named(package: nil, name: "OutCreatedRef")],
                                    return: .named(package: nil, name: "CreatedRef")
                                ),
                            ]
                        ),
                    ]
                )
            ) { fragment in
                fragment.output("ffi.Pointer.fromFunction(\(dartType.name()).ffi_new),")
            },
        ]
    }

    func registerPythonClass(in context: FishyJoesContext) {
        var fieldsAndMethods =
        computedVariables.compactMap {
            context.python(field: $0, of: self, useNativeName: false)
        } +
        methods.compactMap {
            context.python(method: $0, of: self)
        }

        if equatable {
            fieldsAndMethods.append(
                .method(
                    PythonClass.Method(
                        documentation: [],
                        isStatic: false,
                        isOverride: false,
                        name: "__eq__",
                        mangledName: "",
                        parameters: [
                            .init(name: "other", type: .object),
                        ],
                        returnType: .bool,
                        deprecation: nil,
                        implementationKind: .explicitBody(
                            lines: [
                                "if self is other: return True",
                                "if not isinstance(other, \(pythonType.dynamicsString)): return False",
                                "with fishyjoes_runtime.local_handles(self, other) as (self_handle, other_handle):",
                                "    return _impl.iota_\(sourceType.name.mangled)_equals(",
                                "        fishyjoes_runtime.Runtime.shared.env_ref, self_handle, other_handle",
                                "    )",
                            ]
                        )
                    )
                )
            )
            fieldsAndMethods.append(
                .method(
                    PythonClass.Method(
                        documentation: [],
                        isStatic: true,
                        isOverride: false,
                        name: "_equals",
                        mangledName: "\(sourceType.name.mangled)_equals",
                        parameters: [
                            .init(name: "lhs", type: pythonType),
                            .init(name: "rhs", type: .optional(pythonType)),
                        ],
                        returnType: .bool,
                        deprecation: nil,
                        implementationKind: .implementationInSwift(isDefault: false)
                    )
                )
            )
        }
        if hashable {
            fieldsAndMethods.append(
                .method(
                    PythonClass.Method(
                        documentation: [],
                        isStatic: false,
                        isOverride: false,
                        name: "__hash__",
                        mangledName: "get_\(sourceType.name.mangled)_hash",
                        parameters: [],
                        returnType: .int,
                        deprecation: nil,
                        implementationKind: .implementationInSwift(isDefault: false)
                    )
                )
            )
        }

        let (fields, methods) = PythonClass.separate(fieldsAndMethods: fieldsAndMethods)
        let pythonProduct = PythonProductClass(
            module: context.module,
            documentation: documentation,
            namespaces: pythonType.static.namespaces,
            qualifiedName: pythonType.static.name(),
            mangledName: sourceType.name.mangled,
            constructor: .reference,
            fields: fields,
            methods: methods
        ).conforming(to: exportedConformances(in: context), context: context)
        context.add(pythonClass: pythonProduct)
    }

    func pythonSetupParameters(in context: FishyJoesContext) -> [ForeignSetupParameter<PythonType>] {
        let (importLine, implLocalName) = PythonNamingConventions.importImplemenationModule(for: pythonType)
        return [
            .value(
                name: "constructorMethod",
                type: .callable(
                    args: [.consumedSwiftRef, .outCreatedHostRef],
                    return: .createdHostRef
                )
            ) { fragment in
                context.addHeader(to: fragment, importLine)
                fragment.output("\(implLocalName).ffi_new,")
            },
        ]
    }
}
