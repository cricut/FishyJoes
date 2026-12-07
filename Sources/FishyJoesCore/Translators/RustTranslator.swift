import Foundation
import SourceryDataModel

/// Rust target (spike). Rust sits on Iota, the C layer Dart and C# already use: the Swift side
/// (`IotaInterface`) is shared and unchanged; this translator emits only the Rust host side,
/// one file, `rust/generated/src/lib.rs`, on top of the `fishyjoes-runtime` crate.
///
/// Covered: primitives, String, Data, Void, Optional, Array, Result, structs, enums (with
/// associated values), classes, async methods (futures), and Rust closures passed into Swift
/// (sync and async, up to three parameters). Anything else (protocols, dictionaries, sets,
/// tuples, ranges, URL, AttributedString, types from dependency modules, mutating methods) is
/// skipped with a line in `rust/generated/UNSUPPORTED.md`, never a failure.
final class RustTranslator: Translator {
    required init() {}

    private var skipped: [String] = []
    /// Dependency modules that have a generated Rust crate: module name -> the Swift type names that crate generated.
    private var depCrates: [String: Set<String>] = [:]

    /// `<dep>/bindings/swift-interfaces/generated/<M>.fishyjoesmodule` -> `<dep>/bindings/rust/generated/types.txt`
    private func loadDependencyCrates(context: FishyJoesContext) {
        depCrates = [:]
        for (_, modulePath) in context.requiredModulePaths {
            let moduleName = ((modulePath as NSString).lastPathComponent as NSString).deletingPathExtension
            let bindings = ((modulePath as NSString).deletingLastPathComponent as NSString).deletingLastPathComponent
            let manifest = (((bindings as NSString).deletingLastPathComponent as NSString)
                .appendingPathComponent("rust/generated/types.txt"))
            guard let text = try? String(contentsOfFile: manifest, encoding: .utf8) else { continue }
            depCrates[moduleName] = Set(text.split(separator: "\n").map(String.init))
        }
    }

    func setupFragments(context: FishyJoesContext, generatedTypes: [BetterType]) -> [SourceFragment] {
        skipped = []
        loadDependencyCrates(context: context)
        let module = context.module.name
        let resolvedTypes = generatedTypes.map { context.resolve(type: $0) }

        // Local named types, and which of them Rust can represent (fixed point: a struct is
        // representable only if all its stored fields are, and so on).
        var named: [String: TranslatedType] = [:]
        for t in resolvedTypes where t.definingModule == context.module {
            if t is TranslatedStruct || t is TranslatedEnum || t is TranslatedReference {
                named[t.sourceType.name] = t
            } else if t is TranslatedProtocol {
                skip("type \(t.sourceType.name): protocols are not in the Rust spike")
            }
        }
        var supported = Set(named.keys)
        var changed = true
        while changed {
            changed = false
            for name in supported.sorted() {
                guard let t = named[name] else { continue }
                if let reason = memberProblem(t, context: context, supported: supported) {
                    supported.remove(name)
                    skip("type \(name): \(reason)")
                    changed = true
                }
            }
        }

        let typeNames = supported.sorted()
        var externs: [String] = []
        var externSeen = Set<String>()
        func declare(_ line: String, _ symbol: String) {
            if externSeen.insert(symbol).inserted { externs.append(line) }
        }

        var body: [String] = []
        var setup: [String] = []

        // Generic converters: callbacks are untyped, so set up every one Swift registered.
        for t in resolvedTypes {
            let name = t.converterType.name
            switch t {
            case is TranslatedArray: setup.append("fishyjoes::setup_array(\(rustString(name)));")
            // Iota hands a Set to the host exactly like an array (length, values, constructor)
            case is TranslatedSet: setup.append("fishyjoes::setup_array(\(rustString(name)));")
            case is TranslatedDictionary: setup.append("fishyjoes::setup_dictionary(\(rustString(name)));")
            case is TranslatedResult: setup.append("fishyjoes::setup_result(\(rustString(name)));")
            case is TranslatedFuture: setup.append("fishyjoes::setup_future(\(rustString(name)));")
            case let f as TranslatedFunction where !f.isAsync:
                setup.append("fishyjoes::setup_function(\(rustString(name)), \(f.parameters.count));")
            default: break
            }
        }

        for name in typeNames {
            let t = named[name]!
            let rname = rustName(t, module: module)
            let setupName = t.iotaSetupName
            switch t {
            case let s as TranslatedStruct:
                body.append(contentsOf: docs(s.documentation))
                body.append("#[derive(Clone, Debug)]")
                body.append("pub struct \(rname) {")
                for v in s.storedVariables {
                    body.append("    pub \(field(snake(v.name))): \(rustType(context.resolve(type: v.type), context: context, supported: supported)!),")
                }
                body.append("}")
                body.append("fishyjoes::iota_value!(\(rname));")
                var params = ["\(rname)__ctor as *const c_void"]
                let ctorArgs = s.storedVariables.map { v -> (String, String) in
                    (snake(v.name), rustType(context.resolve(type: v.type), context: context, supported: supported)!)
                }
                body.append("extern \"C\" fn \(rname)__ctor(\(ctorArgs.map { "\(argName($0.0)): <\($0.1) as Iota>::C, " }.joined())exn: Exn) -> Obj {")
                body.append("    fishyjoes::guard(exn, || unsafe { \(rname) { \(ctorArgs.map { "\(field($0.0)): <\($0.1) as Iota>::take_c(\(argName($0.0)))" }.joined(separator: ", ")) }.to_obj() })")
                body.append("}")
                for (v, (fname, ftype)) in zip(s.storedVariables, ctorArgs) {
                    body.append("extern \"C\" fn \(rname)__get_\(fname)(o: Obj, exn: Exn) -> <\(ftype) as Iota>::C {")
                    body.append("    fishyjoes::guard(exn, || unsafe { fishyjoes::with_value(o, |v: &mut \(rname)| v.\(field(fname)).to_c()) })")
                    body.append("}")
                    params.append("\(rname)__get_\(fname) as *const c_void")
                    if v.isMutable {
                        body.append("extern \"C\" fn \(rname)__set_\(fname)(o: Obj, n: <\(ftype) as Iota>::C, exn: Exn) {")
                        body.append("    fishyjoes::guard(exn, || unsafe { fishyjoes::with_value(o, |v: &mut \(rname)| v.\(field(fname)) = <\(ftype) as Iota>::take_c(n)) })")
                        body.append("}")
                        params.append("\(rname)__set_\(fname) as *const c_void")
                    }
                }
                declare("fn \(setupName)(env: EnvRef, \(params.indices.map { "p\($0): *const c_void, " }.joined())exn: Exn);", setupName)
                setup.append("{ let mut exn: Obj = null_mut(); \(setupName)(env, \(params.joined(separator: ", ")), &mut exn); fishyjoes::finish::<()>((), exn).expect(\"\(setupName)\"); }")
                body.append(contentsOf: members(of: t, rname: rname, methods: s.methods, fields: s.computedVariables, isValue: true, context: context, supported: supported, declare: declare))

            case let e as TranslatedEnum:
                body.append(contentsOf: docs(e.documentation))
                body.append("#[derive(Clone, Debug)]")
                body.append("pub enum \(rname) {")
                for c in e.cases {
                    let types = c.associatedValues.map { rustType(context.resolve(type: $0.type), context: context, supported: supported)! }
                    body.append(contentsOf: docs(c.documentation).map { "    " + $0 })
                    body.append("    \(variant(c.name))\(types.isEmpty ? "" : "(\(types.joined(separator: ", ")))"),")
                }
                body.append("}")
                body.append("fishyjoes::iota_value!(\(rname));")
                if e.isInhabited {
                    var params: [String] = []
                    body.append("extern \"C\" fn \(rname)__discriminator(o: Obj, exn: Exn) -> isize {")
                    body.append("    fishyjoes::guard(exn, || unsafe { fishyjoes::with_value(o, |v: &mut \(rname)| match v {")
                    for (i, c) in e.cases.enumerated() {
                        let pattern = c.associatedValues.isEmpty ? "" : "(..)"
                        body.append("        \(rname)::\(variant(c.name))\(pattern) => \(i),")
                    }
                    body.append("    }) })")
                    body.append("}")
                    params.append("\(rname)__discriminator as *const c_void")
                    for (index, c) in e.cases.enumerated() {
                        let types = c.associatedValues.map { rustType(context.resolve(type: $0.type), context: context, supported: supported)! }
                        let cn = "case\(index)"
                        let args = types.enumerated().map { "a\($0.offset): <\($0.element) as Iota>::C, " }.joined()
                        let takes = types.enumerated().map { "<\($0.element) as Iota>::take_c(a\($0.offset))" }.joined(separator: ", ")
                        body.append("extern \"C\" fn \(rname)__\(cn)__ctor(\(args)exn: Exn) -> Obj {")
                        body.append("    fishyjoes::guard(exn, || unsafe { \(rname)::\(variant(c.name))\(types.isEmpty ? "" : "(\(takes))").to_obj() })")
                        body.append("}")
                        let outs = types.enumerated().map { "out\($0.offset): *mut <\($0.element) as Iota>::C, " }.joined()
                        let binds = types.indices.map { "v\($0)" }.joined(separator: ", ")
                        let writes = types.indices.map { "*out\($0) = v\($0).to_c();" }.joined(separator: " ")
                        body.append("#[allow(unused_variables)]")
                        body.append("extern \"C\" fn \(rname)__\(cn)__extract(o: Obj, \(outs)exn: Exn) {")
                        if types.isEmpty {
                            body.append("}")
                        } else {
                            body.append("    fishyjoes::guard(exn, || unsafe { fishyjoes::with_value(o, |v: &mut \(rname)| if let \(rname)::\(variant(c.name))(\(binds)) = v { \(writes) }) })")
                            body.append("}")
                        }
                        params.append("\(rname)__\(cn)__ctor as *const c_void")
                        params.append("\(rname)__\(cn)__extract as *const c_void")
                    }
                    // Enum setup has no exn parameter.
                    declare("fn \(setupName)(env: EnvRef\(params.indices.map { ", p\($0): *const c_void" }.joined()));", setupName)
                    setup.append("\(setupName)(env, \(params.joined(separator: ", ")));")
                }
                body.append(contentsOf: members(of: t, rname: rname, methods: e.methods, fields: e.fields, isValue: true, context: context, supported: supported, declare: declare))

            case let r as TranslatedReference:
                body.append("fishyjoes::iota_class! {")
                body.append(contentsOf: docs(r.documentation).map { "    " + $0 })
                body.append("    \(rname)")
                body.append("}")
                declare("fn \(setupName)(env: EnvRef, ctor: *const c_void, exn: Exn);", setupName)
                setup.append("{ let mut exn: Obj = null_mut(); \(setupName)(env, fishyjoes::swift_ref_ctor as *const c_void, &mut exn); fishyjoes::finish::<()>((), exn).expect(\"\(setupName)\"); }")
                body.append(contentsOf: members(of: t, rname: rname, methods: r.methods, fields: r.computedVariables, isValue: false, context: context, supported: supported, declare: declare))

            default:
                break
            }
            body.append("")
        }

        let registerTypes = "FishyJoes_\(module.mangled)_registerTypes"
        declare("fn \(registerTypes)();", registerTypes)

        var lines: [String] = []
        lines.append("// GENERATED BY FishyJoes (Rust target, spike). Do not edit.")
        lines.append("// Module: \(module). Types: \(typeNames.count). Skipped items: \(skipped.count) (see UNSUPPORTED.md).")
        lines.append("#![allow(non_camel_case_types, non_snake_case, dead_code, unused_imports, unused_unsafe, clippy::all, improper_ctypes, irrefutable_let_patterns)]")
        lines.append("")
        lines.append("pub use fishyjoes_runtime as fishyjoes;")
        lines.append("use fishyjoes::{Iota, Obj, Exn, EnvRef, IotaError, IotaAwait};")
        lines.append("use std::ffi::c_void;")
        lines.append("use std::ptr::null_mut;")
        lines.append("")
        lines.append("/// Sets up the Iota env and every \(module) type. Called by every generated method; idempotent.")
        lines.append("pub fn init() {")
        lines.append("    static ONCE: std::sync::Once = std::sync::Once::new();")
        lines.append("    ONCE.call_once(|| unsafe {")
        lines.append("        fishyjoes::init();")
        for dep in depCrates.keys.sorted() { lines.append("        \(dep.lowercased())::init(); // types from \(dep)") }
        lines.append("        \(registerTypes)();")
        lines.append("        let env = fishyjoes::env();")
        for s in setup { lines.append("        \(s)") }
        lines.append("    });")
        lines.append("}")
        lines.append("")
        lines.append("extern \"C\" {")
        for e in externs { lines.append("    \(e)") }
        lines.append("}")
        lines.append("")
        lines.append(contentsOf: body)

        let fragment = SourceFragment(destinationPath: "rust/generated/src/lib.rs")
        fragment.output(lines.joined(separator: "\n"))

        let manifest = SourceFragment(destinationPath: "rust/generated/types.txt")
        manifest.output(typeNames.joined(separator: "\n"))

        let report = SourceFragment(destinationPath: "rust/generated/UNSUPPORTED.md")
        report.output("# Skipped by the Rust target (\(skipped.count))\n")
        for line in skipped.sorted() { report.output("- \(line)") }

        var errorHandle = FileHandle.standardError
        if !skipped.isEmpty {
            print("WARNING: Rust target skipped \(skipped.count) items; see bindings/rust/generated/UNSUPPORTED.md", to: &errorHandle)
        }
        return [fragment, manifest, report]
    }

    // MARK: - Members

    private func members(
        of t: TranslatedType,
        rname: String,
        methods: [Method],
        fields: [Field],
        isValue: Bool,
        context: FishyJoesContext,
        supported: Set<String>,
        declare: (String, String) -> Void
    ) -> [String] {
        var out: [String] = []
        var usedNames = Set<String>()
        let owner = t.sourceType.name

        for f in fields {
            guard let annotation = f.exportAnnotation else { continue }
            if f.isDefaultImplementation { skip("\(owner).\(f.name): protocol default"); continue }
            guard let ftype = rustType(context.resolve(type: f.type), context: context, supported: supported) else {
                skip("\(owner).\(f.name): type \(f.type.name)"); continue
            }
            let symbol = "__iota_get_\(owner)_\(annotation.name)".mangled
            var name = snake(annotation.name)
            if !usedNames.insert(name).inserted { name += "_field"; usedNames.insert(name) }
            let thisParam = f.isStatic ? "" : "this: Obj, "
            declare("fn \(symbol)(env: EnvRef, \(thisParam)exn: Exn) -> <\(ftype) as Iota>::C;", symbol)
            out.append(contentsOf: docs(f.documentation).map { "    " + $0 })
            out.append("    pub fn \(ident(name))(\(f.isStatic ? "" : "&self")) -> Result<\(ftype), IotaError> {")
            out.append("        init();")
            out.append("        unsafe {")
            out.append("            let mut exn: Obj = null_mut();")
            if f.isStatic {
                out.append("            let r = \(symbol)(fishyjoes::env(), &mut exn);")
            } else {
                out.append("            let this = self.to_c();")
                out.append("            let r = \(symbol)(fishyjoes::env(), this, &mut exn);")
                out.append("            <Self as Iota>::release_c(this);")
            }
            out.append("            fishyjoes::finish::<\(ftype)>(r, exn)")
            out.append("        }")
            out.append("    }")
            // Classes only: a struct's Rust value is a copy, so a setter on its Swift side would change nothing here
            if !isValue, !f.isStatic, f.isPubliclyWritable {
                let setSymbol = "__iota_set_\(owner)_\(annotation.name)".mangled
                declare("fn \(setSymbol)(env: EnvRef, this: Obj, new_value: <\(ftype) as Iota>::C, exn: Exn);", setSymbol)
                out.append("    pub fn \(ident("set_" + name))(&self, value: &\(ftype)) -> Result<(), IotaError> {")
                out.append("        init();")
                out.append("        unsafe {")
                out.append("            let mut exn: Obj = null_mut();")
                out.append("            let this = self.to_c();")
                out.append("            let c_value = value.to_c();")
                out.append("            \(setSymbol)(fishyjoes::env(), this, c_value, &mut exn);")
                out.append("            <Self as Iota>::release_c(this);")
                out.append("            <\(ftype) as Iota>::release_c(c_value);")
                out.append("            fishyjoes::finish::<()>((), exn)")
                out.append("        }")
                out.append("    }")
            }
        }

        for m in methods {
            let annotation = m.exportAnnotation
            if m.isDefaultImplementation { skip("\(owner).\(m.name): protocol default"); continue }
            if m.isMutating && isValue { skip("\(owner).\(m.name): mutating methods on value types are not in the Rust spike"); continue }
            var params: [(name: String, type: String)] = []
            var localNames: [String] = []
            var bad: String?
            for p in m.parameters {
                let resolved = context.resolve(type: p.type, generics: annotation.genericOverrides)
                guard let rt = rustType(resolved, context: context, supported: supported) else { bad = p.type.name; break }
                params.append((ident(snake(p.name)), rt))
                localNames.append("c_" + snake(p.name))
            }
            let ret = context.resolve(type: m.returnType, generics: annotation.genericOverrides)
            guard bad == nil, let rret = rustType(ret, context: context, supported: supported) else {
                skip("\(owner).\(m.name): type \(bad ?? m.returnType.name)"); continue
            }
            let symbol = "__iota_\(owner)_\(annotation.name)".mangled
            var name = snake(annotation.name)
            if !usedNames.insert(name).inserted { name += "_\(m.parameters.count)"; usedNames.insert(name) }
            let cParams = (m.isStatic ? "" : "this: Obj, ") + params.map { "\($0.name): <\($0.type) as Iota>::C, " }.joined()
            let cRet = m.isAsync ? "Obj" : "<\(rret) as Iota>::C"
            declare("fn \(symbol)(env: EnvRef, \(cParams)exn: Exn) -> \(cRet);", symbol)
            let rParams = (m.isStatic ? [] : ["&self"]) + params.map { "\($0.name): &\($0.type)" }
            out.append(contentsOf: docs(m.documentation).map { "    " + $0 })
            if m.isAsync {
                out.append("    pub fn \(ident(name))(\(rParams.joined(separator: ", "))) -> IotaAwait<\(rret)> {")
            } else {
                out.append("    pub fn \(ident(name))(\(rParams.joined(separator: ", "))) -> Result<\(rret), IotaError> {")
            }
            out.append("        init();")
            out.append("        unsafe {")
            out.append("            let mut exn: Obj = null_mut();")
            var args = ["fishyjoes::env()"]
            if !m.isStatic {
                out.append("            let this = self.to_c();")
                args.append("this")
            }
            for (p, local) in zip(params, localNames) {
                out.append("            let \(local) = \(p.name).to_c();")
                args.append(local)
            }
            args.append("&mut exn")
            out.append("            let r = \(symbol)(\(args.joined(separator: ", ")));")
            if !m.isStatic { out.append("            <Self as Iota>::release_c(this);") }
            for (p, local) in zip(params, localNames) { out.append("            <\(p.type) as Iota>::release_c(\(local));") }
            out.append(m.isAsync ? "            IotaAwait::new(r, exn)" : "            fishyjoes::finish::<\(rret)>(r, exn)")
            out.append("        }")
            out.append("    }")
        }

        guard !out.isEmpty else { return [] }
        return ["impl \(rname) {"] + out + ["}"]
    }

    // MARK: - Types

    private func memberProblem(_ t: TranslatedType, context: FishyJoesContext, supported: Set<String>) -> String? {
        switch t {
        case let s as TranslatedStruct:
            for v in s.storedVariables where rustType(context.resolve(type: v.type), context: context, supported: supported) == nil {
                return "stored field \(v.name): \(v.type.name)"
            }
            for v in s.storedVariables where refersDirectly(to: s.sourceType.name, context.resolve(type: v.type)) {
                return "stored field \(v.name) contains the struct itself"
            }
        case let e as TranslatedEnum:
            for c in e.cases {
                for v in c.associatedValues {
                    let resolved = context.resolve(type: v.type)
                    if rustType(resolved, context: context, supported: supported) == nil {
                        return "case \(c.name): \(v.type.name)"
                    }
                    if refersDirectly(to: e.sourceType.name, resolved) {
                        return "case \(c.name) is recursive (indirect enums are not in the Rust spike)"
                    }
                }
            }
        default: break
        }
        return nil
    }

    /// True when `t` holds a value of `name` inline (not behind an Array), which Rust can't size.
    private func refersDirectly(to name: String, _ t: TranslatedType) -> Bool {
        switch t {
        case let o as TranslatedOptional: return refersDirectly(to: name, o.wrapped)
        case let r as TranslatedResult: return refersDirectly(to: name, r.success) || refersDirectly(to: name, r.failure)
        case is TranslatedStruct, is TranslatedEnum: return t.sourceType.name == name
        default: return false
        }
    }

    private func rustType(_ t: TranslatedType, context: FishyJoesContext, supported: Set<String>) -> String? {
        switch t {
        case let p as TranslatedPrimitive:
            switch p.sourceType.name.components(separatedBy: ".").last! {
            case "Bool": return "bool"
            case "Int8": return "i8"
            case "Int16": return "i16"
            case "Int32": return "i32"
            case "Int64": return "i64"
            case "Int": return "isize"
            case "Float": return "f32"
            case "Double": return "f64"
            default: return nil
            }
        case let u as TranslatedUnsignedPrimitive:
            switch u.sourceType.name.components(separatedBy: ".").last! {
            case "UInt8": return "u8"
            case "UInt16": return "u16"
            case "UInt32": return "u32"
            case "UInt64": return "u64"
            case "UInt": return "usize"
            default: return nil
            }
        case is TranslatedString: return "String"
        case is TranslatedData: return "fishyjoes::Data"
        case is TranslatedVoid: return "()"
        case let o as TranslatedOptional:
            return rustType(o.wrapped, context: context, supported: supported).map { "Option<\($0)>" }
        case let a as TranslatedArray:
            return rustType(a.elementType, context: context, supported: supported).map { "Vec<\($0)>" }
        case let d as TranslatedDictionary:
            guard let k = rustType(d.keyType, context: context, supported: supported),
                  let v = rustType(d.valueType, context: context, supported: supported) else { return nil }
            return "fishyjoes::Dict<\(k), \(v)>"
        case let set as TranslatedSet:
            // A Vec, not a HashSet: generated types don't implement Hash or Eq
            return rustType(set.elementType, context: context, supported: supported).map { "Vec<\($0)>" }
        case let r as TranslatedResult:
            guard let s = rustType(r.success, context: context, supported: supported),
                  let f = rustType(r.failure, context: context, supported: supported) else { return nil }
            return "Result<\(s), \(f)>"
        case let f as TranslatedFunction:
            guard f.parameters.count <= 3 else { return nil }
            let parts = (f.parameters + [f.returnType]).map { rustType($0, context: context, supported: supported) }
            guard parts.allSatisfy({ $0 != nil }) else { return nil }
            return "fishyjoes::\(f.isAsync ? "AsyncFn" : "Fn")\(f.parameters.count)<\(parts.map { $0! }.joined(separator: ", "))>"
        case is TranslatedStruct, is TranslatedEnum, is TranslatedReference:
            guard t.definingModule == context.module, supported.contains(t.sourceType.name) else { return nil }
            return rustName(t, module: context.module.name)
        case let x as ExternalTranslatedType:
            // A type from another FishyJoes module: usable when that module has a Rust crate that generated it
            let dep = x.definingModule.name
            guard let types = depCrates[dep], types.contains(x.sourceType.name) else { return nil }
            return "\(dep.lowercased())::\(rustName(x, module: dep))"
        default:
            return nil
        }
    }

    // MARK: - Names

    private func rustName(_ t: TranslatedType, module: String) -> String {
        var name = t.sourceType.name
        if name.hasPrefix(module + ".") { name = String(name.dropFirst(module.count + 1)) }
        return name.replacingOccurrences(of: ".", with: "_").mangled
    }

    private func skip(_ what: String) { skipped.append(what) }

    private func rustString(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    private func docs(_ lines: [String]) -> [String] {
        lines.map { "/// " + $0 }
    }

    private func variant(_ name: String) -> String {
        let v = name.prefix(1).uppercased() + name.dropFirst()
        return v == "Self" ? "Self_" : v.mangled
    }

    /// `getVersion` -> `get_version`, `LEDSkill` -> `led_skill`, `requestTimeoutInMs` -> `request_timeout_in_ms`.
    private func snake(_ name: String) -> String {
        let chars = Array(name)
        var out = ""
        for (i, c) in chars.enumerated() {
            if c.isUppercase {
                let prevLower = i > 0 && (chars[i - 1].isLowercase || chars[i - 1].isNumber)
                let nextLower = i + 1 < chars.count && chars[i + 1].isLowercase
                let prevUpper = i > 0 && chars[i - 1].isUppercase
                if i > 0 && (prevLower || (prevUpper && nextLower)) { out += "_" }
                out += c.lowercased()
            } else {
                out.append(c)
            }
        }
        return out.mangled
    }

    private static let keywords: Set<String> = [
        "as", "break", "const", "continue", "crate", "else", "enum", "extern", "false", "fn", "for", "if", "impl", "in",
        "let", "loop", "match", "mod", "move", "mut", "pub", "ref", "return", "self", "Self", "static", "struct", "super",
        "trait", "true", "type", "unsafe", "use", "where", "while", "async", "await", "dyn", "abstract", "become", "box",
        "do", "final", "macro", "override", "priv", "typeof", "unsized", "virtual", "yield", "try", "gen",
    ]

    private func ident(_ name: String) -> String {
        switch name {
        case "self", "Self", "crate", "super": return name + "_"
        default: return Self.keywords.contains(name) ? "r#" + name : name
        }
    }

    private func field(_ name: String) -> String { ident(name) }
    private func argName(_ name: String) -> String { "a_" + name.replacingOccurrences(of: "r#", with: "") }
}
