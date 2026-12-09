import Testing
@testable import FoodSafeCore

/// B-05 and B-06 against the vectors.
@Suite("B-05, B-06 amounts and units")
struct AmountsVectorTests {
    @Test("B-05 amounts", arguments: try Fixtures.vectors(of: "B-05"))
    func b05(_ vector: Vector) throws {
        let unit = try vector.unit("unit")
        let scaled = Amounts.scaled(
            try vector.decimal("amount"),
            servings: try vector.int("servings"),
            base: try vector.int("baseServings")
        )
        switch try vector.string("kind") {
        case "text":
            let want = try vector.expected.string()
            let text = Amounts.amountText(scaled, unit: unit)
            #expect(text == want, "\(vector.label)")
            #expect(text.hasPrefix(Amounts.numberText(scaled, unit: unit) + " "), "\(vector.label)")
        case "displayed":
            let want = try vector.expected.decimalText()
            #expect(Amounts.displayed(scaled, unit: unit) == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }

    @Test("B-06 units", arguments: try Fixtures.vectors(of: "B-06"))
    func b06(_ vector: Vector) throws {
        switch try vector.string("kind") {
        case "comparable":
            let a = try vector.unit("a")
            let b = try vector.unit("b")
            let want = try vector.expected.bool()
            #expect(Amounts.isComparable(a, b) == want, "\(vector.label)")
        case "convert":
            let quantity = try vector.decimal("quantity")
            let from = try vector.unit("from")
            let to = try vector.unit("to")
            let want = try vector.expected.decimalText()
            #expect(Amounts.convert(quantity, from: from, to: to) == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }
}
