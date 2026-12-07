import Foundation

/// A value type with an optional field.
/// <!-- FishyJoes.export(ProbePoint) -->
public struct ProbePoint: Sendable {
    public var x: Double
    public let label: String?

    public init(x: Double, label: String?) {
        self.x = x
        self.label = label
    }
}

/// An error enum with a payload case, shaped like Bifrost's `PhysicalConnectionError`.
/// <!-- FishyJoes.export(ProbeError) -->
public enum ProbeError: Error, Sendable {
    case timedOut
    case failed(reason: String, code: Int)
}

/// Shaped like Bifrost's `GenericPhysicalConnection`: a struct exported by reference, built from
/// async callbacks that the host implements.
/// <!-- FishyJoes.exportReference(ProbeLink) -->
public struct ProbeLink: Sendable {
    private let write: @Sendable (Data, UInt?) async throws -> Result<Int, ProbeError>

    /// <!-- FishyJoes.export(name) -->
    public let name: String

    /// <!-- FishyJoes.export(create) -->
    public init(name: String, write: @escaping @Sendable (Data, UInt?) async throws -> Result<Int, ProbeError>) {
        self.name = name
        self.write = write
    }

    /// Calls the host's write callback and returns what it wrote, or throws its error.
    /// <!-- FishyJoes.export(send) -->
    public func send(data: Data, timeoutMs: UInt?) async throws -> Int {
        try await write(data, timeoutMs).get()
    }
}

/// A class with sync, throwing, async and trapping members.
/// <!-- FishyJoes.exportReference(ProbeBox) -->
public final class ProbeBox: @unchecked Sendable {
    private var points: [ProbePoint] = []

    /// <!-- FishyJoes.export(create) -->
    public init() {}

    /// <!-- FishyJoes.export(add) -->
    public func add(point: ProbePoint) -> Int {
        points.append(point)
        return points.count
    }

    /// <!-- FishyJoes.export(all) -->
    public func all() -> [ProbePoint] { points }

    /// <!-- FishyJoes.export(describe) -->
    public func describe(error: ProbeError) -> String {
        switch error {
        case .timedOut: return "timed out"
        case let .failed(reason, code): return "failed: \(reason) (\(code))"
        }
    }

    /// <!-- FishyJoes.export(makeError) -->
    public func makeError(code: Int) -> ProbeError {
        code == 0 ? .timedOut : .failed(reason: "code \(code)", code: code)
    }

    /// <!-- FishyJoes.export(mustBePositive) -->
    public func mustBePositive(value: Int) throws -> Int {
        guard value > 0 else { throw ProbeError.failed(reason: "not positive", code: value) }
        return value
    }

    /// <!-- FishyJoes.export(echoLater) -->
    public func echoLater(text: String, ms: UInt) async throws -> String {
        try await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000)
        return "later: \(text)"
    }

    /// <!-- FishyJoes.export(reverse) -->
    public func reverse(data: Data) -> Data { Data(data.reversed()) }

    /// Indexes into a string the way Bifrost's key parser does, so a short input traps (crashes).
    /// <!-- FishyJoes.export(trapOnShort) -->
    public func trapOnShort(text: String) -> String {
        let end = text.index(text.startIndex, offsetBy: 8)
        return String(text[text.startIndex..<end])
    }
}
