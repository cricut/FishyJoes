import Foundation

extension AttributedString.Index: IotaReferenceMutator {
    public typealias Constructor = IotaSwiftReferenceConstructor
    fileprivate static var constructor = Env.CallbackMap<Constructor>()

    public static func peekIota(_ value: HostObject, env: Env) throws -> AttributedString.Index {
        try Box<AttributedString.Index>.peekIota(value, env: env).value
    }

    public static func toIota(_ value: AttributedString.Index, env: Env) throws -> HostObject {
        let ptr = Box(value).retainedOpaque()
        return try env.check { exn in constructor[env](ptr, exn) }
    }
}

@_cdecl("FishyJoesCommonRuntime_AttributedString_Index_setup")
public func FishyJoesRuntime_iota_AttributedString_Index_setup(
    envRef: EnvRef,
    constructor: @escaping AttributedString.Index.Constructor,
    _ exn: OutHostException
) {
    let env = Env(envRef)
    if AttributedString.Index.constructor.isInitialized(env) { return }
    AttributedString.Index.constructor[env] = constructor
}

@_cdecl("__iota_FishyJoesCommonRuntime_AttributedString_Index_equals")
public func AttributedString_Index_iotaEquals(
    envRef: EnvRef,
    lhs: HostObject,
    rhs: HostObject,
    _exn: OutHostException
) -> Bool.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        return try Bool.toIota(
            AttributedString.Index.peekIota(lhs, env: env) == AttributedString.Index.peekIota(rhs, env: env),
            env: env
        )
    }
}

@_cdecl("__iota_get_FishyJoesCommonRuntime_AttributedString_Index_hash")
public func AttributedString_Index_iotaHash(
    envRef: EnvRef,
    _iotaThis: HostObject,
    _exn: OutHostException
) -> Int32.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        var index = try AttributedString.Index.peekIota(_iotaThis, env: env)
        // TODO: Switch to using hashValue when available, as Comparable should be, but is not guaranteed to be, compatible with this hash value
        // let hashValue = index.hashValue
        let hashValue = withUnsafeBytes(of: &index) { (bytes: UnsafeRawBufferPointer) -> Int in
            var hasher = Hasher()
            hasher.combine(bytes: bytes)
            return hasher.finalize()
        }
        return try Int32.toIota(
            Int32(truncatingIfNeeded: hashValue),
            env: env
        )
    }
}

@_cdecl("__iota_FishyJoesCommonRuntime_AttributedString_Index_compare")
public func AttributedString_Index_iotaCompare(
    envRef: EnvRef,
    _iotaThis: HostObject,
    other: HostObject,
    _exn: OutHostException
) -> Int.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        let thisComparable = try AttributedString.Index.peekIota(_iotaThis, env: env)
        let otherComparable = try AttributedString.Index.peekIota(other, env: env)
        return try Int.toIota(
            thisComparable < otherComparable ? -1 : thisComparable > otherComparable ? 1 : 0,
            env: env
        )
    }
}
