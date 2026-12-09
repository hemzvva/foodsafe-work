import Foundation
import Testing
@testable import FoodSafeCore

/// The accepted and refused shapes, the rounding and the integer conversion of CORE-API §2.4.
@Suite("DecimalSupport")
struct DecimalSupportTests {
    @Test("DecimalSupport parseDecimal accepts digits and up to six decimals", arguments: [
        "0", "12", "0.5", "7.250000", "007", "12345678901234567890123456789012345678",
    ])
    func accepted(text: String) {
        #expect(DecimalSupport.parseDecimal(text) != nil)
    }

    @Test("DecimalSupport parseDecimal refuses every other shape", arguments: [
        "", ".5", "5.", "1e3", "-1", "+1", "1,5", "12abc", " 1", "1 ", "1.1234567", "１",
    ])
    func refused(text: String) {
        #expect(DecimalSupport.parseDecimal(text) == nil)
    }

    @Test("DecimalSupport parseDecimal keeps the value")
    func value() throws {
        let half = try #require(DecimalSupport.parseDecimal("0.5"))
        #expect(half == Decimal(1) / Decimal(2))
        #expect(DecimalSupport.parseDecimal("7.250000") == Decimal(7) + Decimal(1) / Decimal(4))
    }

    @Test("DecimalSupport roundHalfUp rounds a tie up")
    func rounding() throws {
        let twoAndHalf = try #require(DecimalSupport.parseDecimal("2.5"))
        #expect(DecimalSupport.roundHalfUp(twoAndHalf, scale: 0) == 3)
        let eighth = try #require(DecimalSupport.parseDecimal("0.125"))
        let justBelow = try #require(DecimalSupport.parseDecimal("0.12499"))
        #expect(DecimalSupport.roundHalfUp(eighth, scale: 2) == DecimalSupport.parseDecimal("0.13"))
        #expect(DecimalSupport.roundHalfUp(justBelow, scale: 2) == DecimalSupport.parseDecimal("0.12"))
        // A scale above 6 is clamped to 6.
        let third = Decimal(1) / Decimal(3)
        #expect(DecimalSupport.roundHalfUp(third, scale: 9) == DecimalSupport.parseDecimal("0.333333"))
    }

    @Test("DecimalSupport scaledInt is nil beyond the limit")
    func scaledInt() throws {
        #expect(DecimalSupport.scaledInt(Decimal(1_000_000_000_000_000), scale: 0) == 1_000_000_000_000_000)
        #expect(DecimalSupport.scaledInt(Decimal(1_000_000_000_000_001), scale: 0) == nil)
        #expect(DecimalSupport.scaledInt(Decimal(-1_000_000_000_000_001), scale: 0) == nil)
        let half = try #require(DecimalSupport.parseDecimal("1.25"))
        #expect(DecimalSupport.scaledInt(half, scale: 1) == 13)
    }

    @Test("DecimalSupport ratio divides, or gives 0")
    func ratio() {
        #expect(DecimalSupport.ratio(1, 2) == Decimal(1) / Decimal(2))
        #expect(DecimalSupport.ratio(3, 0) == 0)
    }
}
