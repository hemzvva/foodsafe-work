import Testing
@testable import FoodSafeCore

/// B-20 against the vectors.
@Suite("B-20 starter list")
struct StarterVectorTests {
    @Test("B-20 starter row", arguments: try Fixtures.vectors(of: "B-20"))
    func b20(_ vector: Vector) throws {
        let content = try Fixtures.content()
        let ingredientId = try vector.string("ingredientId")
        let ingredient = try #require(content.ingredient(ingredientId))
        let row = StarterList.row(
            for: ingredient,
            today: try vector.day("today"),
            id: "test-id",
            addedAt: 0
        )
        let expected = vector.expected
        let quantity = try expected.required("quantity").decimalText()
        let starting = try expected.required("startingQuantity").decimalText()
        let unit = try expected.required("unit").unit()
        let zone = try expected.required("zone").zone()
        let expiry = try expected.required("expiryDate").day()
        let estimate = try expected.required("expiryIsEstimate").bool()
        #expect(row.ingredientId == ingredientId, "\(vector.label)")
        #expect(row.name == ingredient.name, "\(vector.label)")
        #expect(row.quantity == quantity, "\(vector.label)")
        #expect(row.startingQuantity == starting, "\(vector.label)")
        #expect(row.unit == unit, "\(vector.label)")
        #expect(row.zone == zone, "\(vector.label)")
        #expect(row.expiry == expiry, "\(vector.label)")
        #expect(row.isEstimate == estimate, "\(vector.label)")
    }
}
