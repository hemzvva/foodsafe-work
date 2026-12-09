import Testing
@testable import FoodSafeCore

/// B-07, B-11 and B-12 against the vectors.
@Suite("B-07, B-11, B-12 kitchen")
struct KitchenVectorTests {
    @Test("B-07 availability", arguments: try Fixtures.vectors(of: "B-07"))
    func b07(_ vector: Vector) throws {
        let content = try Fixtures.content()
        let want = try vector.expected.bool()
        switch try vector.string("kind") {
        case "kitchen":
            let rows = try Fixtures.kitchen(try vector.string("kitchen"), content: content)
            let got = Availability.isAvailable(
                ingredientId: try vector.string("ingredientId"),
                amount: try vector.decimal("amount"),
                unit: try vector.unit("unit"),
                rows: rows,
                today: try vector.day("today")
            )
            #expect(got == want, "\(vector.label)")
        case "rows":
            let rows = try Fixtures.rows(try vector.array("rows"), content: content)
            let line = try vector.value("line")
            let amount = Amounts.scaled(
                try line.required("amount").decimalText(),
                servings: try vector.int("servings"),
                base: try vector.int("baseServings")
            )
            let got = Availability.isAvailable(
                ingredientId: try line.required("ingredientId").string(),
                amount: amount,
                unit: try line.required("unit").unit(),
                rows: rows,
                today: try vector.day("today")
            )
            #expect(got == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }

    @Test("B-11 stock state", arguments: try Fixtures.vectors(of: "B-11"))
    func b11(_ vector: Vector) throws {
        let got = StockRules.state(
            quantity: try vector.decimal("quantity"),
            startingQuantity: try vector.decimal("startingQuantity")
        )
        #expect(VectorText.text(got) == vector.expected, "\(vector.label)")
    }

    @Test("B-12 order and search", arguments: try Fixtures.vectors(of: "B-12"))
    func b12(_ vector: Vector) throws {
        let content = try Fixtures.content()
        switch try vector.string("kind") {
        case "order":
            let rows = try Fixtures.kitchen(try vector.string("kitchen"), content: content)
            let got = StockRules.sorted(rows, today: try vector.day("today")).map(\.id)
            let want = try vector.expectedTexts()
            #expect(got == want, "\(vector.label)")
        case "orderRows":
            let rows = try Fixtures.rows(try vector.array("rows"), content: content)
            let got = StockRules.sorted(rows, today: try vector.day("today")).map(\.id)
            let want = try vector.expectedTexts()
            #expect(got == want, "\(vector.label)")
        case "search":
            let rows = try Fixtures.kitchen(try vector.string("kitchen"), content: content)
            let got = StockRules.search(
                rows,
                text: try vector.string("text"),
                zone: try vector.optionalZone("zone")
            ).map(\.id)
            let want = try vector.expectedTexts()
            #expect(got == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }
}
