import Foundation

extension AttributedString.CharacterView: IotaReferenceMutator {
    public typealias Constructor = IotaSwiftReferenceConstructor
    fileprivate static var constructor = Env.CallbackMap<Constructor>()

    public static func peekIota(_ value: HostObject, env: Env) throws -> AttributedString.CharacterView {
        try Box<AttributedString.CharacterView>.peekIota(value, env: env).value
    }

    public static func toIota(_ value: AttributedString.CharacterView, env: Env) throws -> HostObject {
        let ptr = Box(value).retainedOpaque()
        return try env.check { exn in constructor[env](ptr, exn) }
    }
}

@_cdecl("FishyJoesCommonRuntime_AttributedString_CharacterView_setup")
public func FishyJoesRuntime_iota_AttributedString_CharacterView_setup(
    envRef: EnvRef,
    constructor: @escaping AttributedString.CharacterView.Constructor,
    _ exn: OutHostException
) {
    let env = Env(envRef)
    if AttributedString.CharacterView.constructor.isInitialized(env) { return }
    AttributedString.CharacterView.constructor[env] = constructor
}

@_cdecl("__iota_get_FishyJoesCommonRuntime_AttributedString_CharacterView_startIndex")
public func __iota_get_FishyJoesCommonRuntime_AttributedString_CharacterView_startIndex(
    envRef: EnvRef,
    _iotaThis: HostObject,
    _exn: OutHostException
) -> AttributedString.Index.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        try AttributedString.Index.toIota(
            AttributedString.CharacterView.peekIota(_iotaThis, env: env).startIndex,
            env: env
        )
    }
}

@_cdecl("__iota_get_FishyJoesCommonRuntime_AttributedString_CharacterView_endIndex")
public func __iota_get_FishyJoesCommonRuntime_AttributedString_CharacterView_endIndex(
    envRef: EnvRef,
    _iotaThis: HostObject,
    _exn: OutHostException
) -> AttributedString.Index.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        try AttributedString.Index.toIota(
            AttributedString.CharacterView.peekIota(_iotaThis, env: env).endIndex,
            env: env
        )
    }
}

@_cdecl("__iota_FishyJoesCommonRuntime_AttributedString_CharacterView_indexBefore")
public func __iota_FishyJoesCommonRuntime_AttributedString_CharacterView_indexBefore(
    envRef: EnvRef,
    _iotaThis: HostObject,
    i: AttributedString.Index.CType,
    _exn: OutHostException
) -> AttributedString.Index.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        return try AttributedString.Index.toIota(
            AttributedString.CharacterView.peekIota(_iotaThis, env: env).index(
                before: try AttributedString.Index.peekIota(i, env: env)
            ),
            env: env
        )
    }
}

@_cdecl("__iota_FishyJoesCommonRuntime_AttributedString_CharacterView_indexAfter")
public func __iota_FishyJoesCommonRuntime_AttributedString_CharacterView_indexAfter(
    envRef: EnvRef,
    _iotaThis: HostObject,
    i: AttributedString.Index.CType,
    _exn: OutHostException
) -> AttributedString.Index.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        return try AttributedString.Index.toIota(
            AttributedString.CharacterView.peekIota(_iotaThis, env: env).index(
                after: try AttributedString.Index.peekIota(i, env: env)
            ),
            env: env
        )
    }
}

@_cdecl("__iota_FishyJoesCommonRuntime_AttributedString_CharacterView_elementAt")
public func __iota_FishyJoesCommonRuntime_AttributedString_CharacterView_elementAt(
    envRef: EnvRef,
    _iotaThis: HostObject,
    index: AttributedString.Index.CType,
    _exn: OutHostException
) -> Swift.String.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        return try Swift.String.toIota(
            String(
                AttributedString.CharacterView.peekIota(_iotaThis, env: env)[
                    try AttributedString.Index.peekIota(index, env: env)
                ]
            ),
            env: env
        )
    }
}
