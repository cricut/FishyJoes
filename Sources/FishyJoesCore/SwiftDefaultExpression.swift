import Foundation

indirect enum SwiftDefaultExpression: Equatable {
    case nilLiteral
    case boolLiteral(Bool)
    case integerLiteral(String)
    case floatingPointLiteral(Double)
    case other(String)

    static func parse(_ value: String) -> SwiftDefaultExpression {
        switch value.trimmingCharacters(in: .whitespacesAndNewlines) {
        case "nil":
            return .nilLiteral
        case "true":
            return .boolLiteral(true)
        case "false":
            return .boolLiteral(false)
        case let value where matches(value, intMatcher):
            return .integerLiteral(value)
        case let value where matches(value, floatMatcher):
            guard let doubleValue = Double(value) else { return .other(value) }
            return .floatingPointLiteral(doubleValue)
        case let value:
            return .other(value)
        }
    }

    static let intMatcher = try! NSRegularExpression(
        pattern: #"^-?[0-9]+$"#
    )

    static let floatMatcher = try! NSRegularExpression(
        pattern: #"^-?([0-9]+\.[0-9]*|[0-9]*\.[0-9]+)([eE][+-]?[0-9]+)?$"#
    )

    private static func matches(_ value: String, _ pattern: NSRegularExpression) -> Bool {
        pattern.firstMatch(in: value, range: NSRange(location: 0, length: value.utf16.count)) != nil
    }
}

extension SwiftDefaultExpression {
    var intLiteral: String? {
        switch self {
        case .integerLiteral(let intString):
            return intString
        case .other("Int8.min"):
            return String(Int8.min)
        case .other("Int8.max"):
            return String(Int8.max)
        case .other("Int16.min"):
            return String(Int16.min)
        case .other("Int16.max"):
            return String(Int16.max)
        case .other("Int32.min"):
            return String(Int32.min)
        case .other("Int32.max"):
            return String(Int32.max)
        case .other("Int64.min"):
            return String(Int64.min)
        case .other("Int64.max"):
            return String(Int64.max)
        case .other("Int.min"):
            print("WARNING: Int.min cannot be used as an exported default parameter, as its value depends on the platform")
            return nil
        case .other("Int.max"):
            print("WARNING: Int.max cannot be used as an exported default parameter, as its value depends on the platform")
            return nil
        case .other("UInt8.min"):
            return String(UInt8.min)
        case .other("UInt8.max"):
            return String(UInt8.max)
        case .other("UInt16.min"):
            return String(UInt16.min)
        case .other("UInt16.max"):
            return String(UInt16.max)
        case .other("UInt32.min"):
            return String(UInt32.min)
        case .other("UInt32.max"):
            return String(UInt32.max)
        case .other("UInt64.min"):
            return String(UInt64.min)
        case .other("UInt64.max"):
            return String(UInt64.max)
        case .other("UInt.min"):
            print("WARNING: UInt.min cannot be used as an exported default parameter, as its value depends on the platform")
            return nil
        case .other("UInt.max"):
            print("WARNING: UInt.max cannot be used as an exported default parameter, as its value depends on the platform")
            return nil
        default:
            return nil
        }
    }

    var floatLiteral: String? {
        let value: Double
        switch self {
        case let .floatingPointLiteral(doubleValue):
            value = doubleValue
        case .other("Double.ulpOfOne"):
            value = Double.ulpOfOne
        case .other("Double.ulpOfOne.squareRoot()"):
            value = Double.ulpOfOne.squareRoot()
        default:
            return nil
        }
        return String(value)
            .replacingOccurrences(of: "e", with: "E")
            .replacingOccurrences(of: "E-0", with: "E-")
            .replacingOccurrences(of: "E+0", with: "E+")
    }
}
