@testable import FishyJoesCore
import XCTest

final class SwiftDefaultExpressionTests: XCTestCase {
    func testParseLiterals() {
        XCTAssertEqual(SwiftDefaultExpression.parse("nil"), .nilLiteral)
        XCTAssertEqual(SwiftDefaultExpression.parse("true"), .boolLiteral(true))
        XCTAssertEqual(SwiftDefaultExpression.parse("false"), .boolLiteral(false))
        XCTAssertEqual(SwiftDefaultExpression.parse("-42"), .integerLiteral("-42"))
        XCTAssertEqual(SwiftDefaultExpression.parse("3.14"), .floatingPointLiteral(3.14))
    }

    func testIntegerLimitValues() {
        XCTAssertEqual(SwiftDefaultExpression.parse("Int8.min").intLiteral, "-128")
        XCTAssertEqual(SwiftDefaultExpression.parse("UInt8.max").intLiteral, "255")
        XCTAssertNil(SwiftDefaultExpression.parse("Double.ulpOfOne").intLiteral)
    }

    func testFloatingPointConstantValues() {
        XCTAssertEqual(
            SwiftDefaultExpression.parse("Double.ulpOfOne").floatLiteral,
            "2.220446049250313E-16"
        )
        XCTAssertEqual(
            SwiftDefaultExpression.parse("Double.ulpOfOne.squareRoot()").floatLiteral,
            "1.4901161193847656E-8"
        )
        XCTAssertNil(SwiftDefaultExpression.parse("Double.ulpOfOne.nextUp()").floatLiteral)
    }
}
