import FoodSafeCore
@testable import FoodSafeData
import Testing

@MainActor
@Suite("Data: the fixture kitchens")
struct KitchenFixtureTests {
    @Test("I-11 each row of the fixture kitchens goes in through the writer and comes out equal, field by field")
    func kitchens() throws {
        let content = try KitchenFixtures.content()
        let kitchens = try KitchenFixtures.kitchens()
        #expect(!kitchens.isEmpty)
        for name in kitchens.keys.sorted() {
            let entries = try #require(kitchens[name])
            var remainingIds = entries.map(\.id)
            let store = try makeStore(content: content, makeId: {
                remainingIds.isEmpty ? testUUID(0) : remainingIds.removeFirst()
            })
            for entry in entries {
                let expected = try entry.row(content: content)
                let notes = entry.notes ?? ""
                let starting = expected.startingQuantity
                var written = try store.add(
                    draft(
                        ingredientId: expected.ingredientId,
                        name: expected.name,
                        quantity: starting,
                        unit: expected.unit,
                        zone: expected.zone,
                        expiry: expected.expiry,
                        isEstimate: expected.isEstimate,
                        notes: notes
                    ),
                    at: expected.addedAt
                )
                if expected.quantity != starting {
                    written = try store.update(
                        id: expected.id,
                        draft(
                            ingredientId: expected.ingredientId,
                            name: expected.name,
                            quantity: expected.quantity,
                            unit: expected.unit,
                            zone: expected.zone,
                            expiry: expected.expiry,
                            isEstimate: expected.isEstimate,
                            notes: notes
                        )
                    )
                }
                let read = try #require(try store.stock().first { $0.id == expected.id })
                #expect(read.row.id == expected.id)
                #expect(read.row.ingredientId == expected.ingredientId)
                #expect(read.row.name == expected.name)
                #expect(read.row.quantity == expected.quantity)
                #expect(read.row.startingQuantity == expected.startingQuantity)
                #expect(read.row.unit == expected.unit)
                #expect(read.row.zone == expected.zone)
                #expect(read.row.expiry == expected.expiry)
                #expect(read.row.addedAt == expected.addedAt)
                #expect(read.row.isEstimate == expected.isEstimate)
                #expect(read.notes == notes)
                #expect(read.row == expected)
                #expect(written.row == expected)
            }
        }
    }
}
