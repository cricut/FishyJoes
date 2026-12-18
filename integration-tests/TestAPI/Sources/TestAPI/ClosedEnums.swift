import Foundation

/// A closed enum with no payload. The host sends it into Swift; Swift never sees a case it does not know.
/// <!-- FishyJoes.export(ClosedMode) -->
public enum ClosedMode: Equatable {
    case a
    case b
}

/// <!-- FishyJoes.export(ClosedModeHolder) -->
public struct ClosedModeHolder {
    public var mode: ClosedMode

    public init(mode: ClosedMode) {
        self.mode = mode
    }
}

/// <!-- FishyJoes.export(ClosedEnums) -->
public enum ClosedEnums {
    /// <!-- FishyJoes.export(takeSync) -->
    public static func takeSync(_ mode: ClosedMode) -> String { "\(mode)" }

    /// <!-- FishyJoes.export(takeHolder) -->
    public static func takeHolder(_ holder: ClosedModeHolder) -> String { "\(holder.mode)" }

    /// <!-- FishyJoes.export(takeAsync) -->
    public static func takeAsync(_ mode: ClosedMode) async -> String { "\(mode)" }

    /// The host closure returns the enum, so a host value crosses into Swift on the way out of the closure.
    /// <!-- FishyJoes.export(callClosure) -->
    public static func callClosure(_ closure: @escaping () async throws -> ClosedMode) async -> String {
        do {
            return "got \(try await closure())"
        } catch {
            return "threw: \(error)"
        }
    }
}
