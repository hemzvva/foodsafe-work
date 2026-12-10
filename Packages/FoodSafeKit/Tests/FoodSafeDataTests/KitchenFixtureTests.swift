import FoodSafeCore
@testable import FoodSafeData
import Testing
import SwiftData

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
                let allRows = try store.testContext.fetch(FetchDescriptor<StoredRow>())
                let storedRow = try #require(allRows.first { $0.id == expected.id })
                let expectedQuantity = try #require(DecimalSupport.scaledInt(expected.quantity, scale: 2))
                let expectedStarting = try #require(DecimalSupport.scaledInt(expected.startingQuantity, scale: 2))
                #expect(storedRow.quantityHundredths == expectedQuantity)
                #expect(storedRow.startingHundredths == expectedStarting)
            }
        }
    }

    @Test("I-13 a malformed instant is an error, not midnight")
    func malformedInstant() throws {
        #expect(throws: FixtureError.self) { try KitchenFixtures.epoch("2026-04-10T08:01:00") }
        #expect(throws: FixtureError.self) { try KitchenFixtures.epoch("2026-04-10Txx:01:00Z") }
        #expect(throws: FixtureError.self) { try KitchenFixtures.epoch("2026-04-10 08:01") }
        let midnight = try KitchenFixtures.epoch("2026-04-10")
        let day = try KitchenFixtures.day("2026-04-10")
        #expect(midnight == day.dayNumber * 86_400)
    }
}
