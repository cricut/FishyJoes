extension AttributeContainer.FoundationAttributes: IotaReferenceMutator {
    public typealias Constructor = IotaSwiftReferenceConstructor
    fileprivate static var constructor = Env.CallbackMap<Constructor>()

    public static func peekIota(_ value: HostObject, env: Env) throws -> AttributeContainer.FoundationAttributes {
        try Box<AttributeContainer.FoundationAttributes>.peekIota(value, env: env).value
    }

    public static func toIota(_ value: AttributeContainer.FoundationAttributes, env: Env) throws -> HostObject {
        let ptr = Box(value).retainedOpaque()
        return try env.check { exn in constructor[env](ptr, exn) }
    }
}

@_cdecl("FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_setup")
public func FishyJoesRuntime_iota_AttributeContainer_FoundationAttributes_setup(
    envRef: EnvRef,
    constructor: @escaping AttributeContainer.FoundationAttributes.Constructor,
    _ exn: OutHostException
) {
    let env = Env(envRef)
    if AttributeContainer.FoundationAttributes.constructor.isInitialized(env) { return }
    AttributeContainer.FoundationAttributes.constructor[env] = constructor
}

@_cdecl("__iota_get_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_link")
public func __iota_get_FishyJoesRuntime_AttributeContainer_FoundationAttributes_Link(
    envRef: EnvRef,
    _iotaThis: HostObject,
    _exn: OutHostException
) -> OptionalConverter<FishyJoesCommonRuntime.URL>.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        try OptionalConverter<FishyJoesCommonRuntime.URL>.toIota(
            AttributeContainer.FoundationAttributes.peekIota(_iotaThis, env: env).link,
            env: env
        )
    }
}

@_cdecl("__iota_set_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_link")
public func __iota_set_FishyJoesRuntime_AttributeContainer_FoundationAttributes_Link(
    envRef: EnvRef,
    _iotaThis: HostObject,
    newValue: OptionalConverter<FishyJoesCommonRuntime.URL>.CType,
    _exn: OutHostException
) {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        try AttributeContainer.FoundationAttributes.withMutatingIota(_iotaThis, env: env) { value in
            value.link = try OptionalConverter<FishyJoesCommonRuntime.URL>.peekIota(newValue, env: env)
        }
    }
}

@_cdecl("__iota_get_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_languageIdentifier")
public func __iota_get_FishyJoesRuntime_AttributeContainer_FoundationAttributes_LanguageIdentifier(
    envRef: EnvRef,
    _iotaThis: HostObject,
    _exn: OutHostException
) -> OptionalConverter<Swift.String>.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        try OptionalConverter<Swift.String>.toIota(
            AttributeContainer.FoundationAttributes.peekIota(_iotaThis, env: env).languageIdentifier,
            env: env
        )
    }
}

@_cdecl("__iota_set_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_languageIdentifier")
public func __iota_set_FishyJoesRuntime_AttributeContainer_FoundationAttributes_LanguageIdentifier(
    envRef: EnvRef,
    _iotaThis: HostObject,
    newValue: OptionalConverter<Swift.String>.CType,
    _exn: OutHostException
) {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        try AttributeContainer.FoundationAttributes.withMutatingIota(_iotaThis, env: env) { value in
            value.languageIdentifier = try OptionalConverter<Swift.String>.peekIota(newValue, env: env)
        }
    }
}

@_cdecl("__iota_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_equals")
public func AttributeContainer_FoundationAttributes_iotaEquals(
    envRef: EnvRef,
    lhs: HostObject,
    rhs: HostObject,
    _exn: OutHostException
) -> Bool.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        return try Bool.toIota(
            AttributeContainer.FoundationAttributes.peekIota(lhs, env: env) == AttributeContainer.FoundationAttributes.peekIota(rhs, env: env),
            env: env
        )
    }
}
@_cdecl("__iota_get_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_hash")
public func AttributeContainer_FoundationAttributes_iotaHash(
    envRef: EnvRef,
    _iotaThis: HostObject,
    _exn: OutHostException
) -> Int32.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        try Int32.toIota(
            Int32(truncatingIfNeeded: AttributeContainer.FoundationAttributes.peekIota(_iotaThis, env: env).hashValue),
            env: env
        )
    }
}

@_cdecl("__iota_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_createEmpty")
public func __iota_FishyJoesRuntime_AttributeContainer_FoundationAttributes_createEmpty(
    envRef: EnvRef,
    _exn: OutHostException
) -> AttributeContainer.FoundationAttributes.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        return try AttributeContainer.FoundationAttributes.toIota(
            AttributeContainer.FoundationAttributes(),
            env: env
        )
    }
}

@_cdecl("__iota_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_createFromContainer")
public func __iota_FishyJoesRuntime_AttributeContainer_FoundationAttributes_createFromContainer(
    envRef: EnvRef,
    container: FishyJoesCommonRuntime.AttributeContainer.CType,
    _exn: OutHostException
) -> AttributeContainer.FoundationAttributes.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        return try AttributeContainer.FoundationAttributes.toIota(
            AttributeContainer.FoundationAttributes(
                try FishyJoesCommonRuntime.AttributeContainer.peekIota(container, env: env)
            ),
            env: env
        )
    }
}

@_cdecl("__iota_FishyJoesCommonRuntime_AttributeContainer_FoundationAttributes_asContainer")
public func __iota_FishyJoesRuntime_AttributeContainer_FoundationAttributes_asContainer(
    envRef: EnvRef,
    _iotaThis: HostObject,
    _exn: OutHostException
) -> AttributeContainer.CType {
    let env = Env(envRef)
    return env.catching(to: _exn) {
        try AttributeContainer.toIota(
            AttributeContainer(AttributeContainer.FoundationAttributes.peekIota(_iotaThis, env: env)),
            env: env
        )
    }
}
