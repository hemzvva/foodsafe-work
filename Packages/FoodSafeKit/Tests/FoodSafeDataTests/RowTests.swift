import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: rows")
struct RowTests {
    @Test("T-11 every field of a catalog row, a custom row, an estimate and an emoji note comes back equal")
    func roundTrip() throws {
        let store = try makeStore()
        let expiry = someDay.adding(days: 5)
        let catalog = try store.add(
            draft(
                ingredientId: "tomato",
                name: "Tomato",
                quantity: 2,
                unit: .g,
                zone: .pantry,
                expiry: expiry,
                isEstimate: false,
                notes: "one note"
            ),
            at: 1000
        )
        let custom = try store.add(
            draft(
                ingredientId: nil,
                name: "Custom 🍅",
                quantity: 1,
                unit: .pcs,
                zone: .freezer,
                expiry: expiry,
                isEstimate: true,
                notes: "👨‍👩‍👧‍👦 e\u{301}"
            ),
            at: 2000
        )
        let stock = try store.stock()
        #expect(stock.count == 2)
        #expect(stock.first { $0.id == catalog.id } == catalog)
        #expect(stock.first { $0.id == custom.id } == custom)
        #expect(stock.first { $0.id == catalog.id }?.row.expiry == expiry)
        #expect(stock.first { $0.id == custom.id }?.row.addedAt == 2000)
        #expect(stock.first { $0.id == custom.id }?.row.isEstimate == true)
        #expect(stock.first { $0.id == custom.id }?.notes == "👨‍👩‍👧‍👦 e\u{301}")
    }

    @Test("T-11 a decimal comes back with the digits it went in with", arguments: [
        ("0.01", 1), ("0.97", 97), ("1234.56", 123_456), ("99999.99", 9_999_999),
    ])
    func decimals(text: String, hundredths: Int) throws {
        let store = try makeStore()
        let value = try dec(text)
        let record = try store.add(draft(quantity: value), at: 0)
        #expect(record.row.quantity == DecimalSupport.ratio(hundredths, 100))
        let read = try store.stock().first { $0.id == record.id }
        #expect(read?.row.quantity == DecimalSupport.ratio(hundredths, 100))
        #expect(read?.row.quantity.description == DecimalSupport.ratio(hundredths, 100).description)
    }

    @Test("T-11 0.005 is stored as 0.01 and 0.004 is invalid")
    func halfUp() throws {
        let store = try makeStore()
        let record = try store.add(draft(quantity: try dec("0.005")), at: 0)
        #expect(record.row.quantity == DecimalSupport.ratio(1, 100))
        #expect(throws: WriteError.invalid("quantity")) {
            try store.add(draft(quantity: try dec("0.004")), at: 0)
        }
    }

    @Test("T-11 a catalog row shows the current catalog name, and the stored name when the ingredient left")
    func nameSnapshot() throws {
        let container = try makeContainer()
        let tomato = TestContent.ingredient("tomato", name: "Tomato")
        let storeA = try makeStore(content: TestContent.bundle(ingredients: [tomato], recipes: []), container: container)
        let added = try storeA.add(draft(ingredientId: "tomato", name: "Tomato"), at: 0)

        let renamed = TestContent.ingredient("tomato", name: "Cherry Tomato")
        let storeB = try makeStore(content: TestContent.bundle(ingredients: [renamed], recipes: []), container: container)
        #expect(try storeB.stock().first { $0.id == added.id }?.row.name == "Cherry Tomato")

        let storeC = try makeStore(content: TestContent.bundle(ingredients: [], recipes: []), container: container)
        #expect(try storeC.stock().first { $0.id == added.id }?.row.name == "Tomato")
    }

    @Test("T-11 an outcome keeps the name it had on the day")
    func outcomeNameSnapshot() throws {
        let container = try makeContainer()
        let tomato = TestContent.ingredient("tomato", name: "Tomato")
        let storeA = try makeStore(content: TestContent.bundle(ingredients: [tomato], recipes: []), container: container)
        let added = try storeA.add(draft(ingredientId: "tomato", name: "Tomato"), at: 0)
        _ = try storeA.remove(id: added.id, kind: .thrownAway, at: 10, today: someDay)

        let renamed = TestContent.ingredient("tomato", name: "Cherry Tomato")
        let storeB = try makeStore(content: TestContent.bundle(ingredients: [renamed], recipes: []), container: container)
        let outcomes = try storeB.testContext.fetch(FetchDescriptor<StoredOutcome>())
        #expect(outcomes.count == 1)
        #expect(outcomes.first?.name == "Tomato")
    }

    @Test("T-11 update renames a custom row, keeps a catalog name, and moves the starting quantity up only")
    func updateRules() throws {
        let store = try makeStore()
        let added = try store.add(draft(name: "Old", quantity: 2), at: 500)
        let raised = try store.update(id: added.id, draft(name: "New", quantity: 5))
        #expect(raised.row.name == "New")
        #expect(raised.row.quantity == 5)
        #expect(raised.row.startingQuantity == 5)
        #expect(raised.row.id == added.id)
        #expect(raised.row.addedAt == 500)
        #expect(raised.row.ingredientId == nil)
        let lowered = try store.update(id: added.id, draft(name: "New", quantity: 3))
        #expect(lowered.row.startingQuantity == 5)
        #expect(lowered.row.quantity == 3)

        let catalog = try store.add(draft(ingredientId: "tomato", name: "Tomato"), at: 0)
        let renamed = try store.update(id: catalog.id, draft(ingredientId: "tomato", name: "Other"))
        #expect(renamed.row.name == "tomato")
        #expect(renamed.row.ingredientId == "tomato")
        #expect(renamed.row.addedAt == 0)
    }

    @Test("T-11 update and remove of an unknown id throw notFound")
    func notFound() throws {
        let store = try makeStore()
        #expect(throws: WriteError.notFound) {
            try store.update(id: testUUID(99), draft())
        }
        #expect(throws: WriteError.notFound) {
            try store.remove(id: testUUID(99), kind: .delete, at: 0, today: someDay)
        }
    }

    @Test("T-11 add refuses a bad name, a bad ingredient and a bad quantity")
    func addChecks() throws {
        let store = try makeStore()
        #expect(throws: WriteError.invalid("name")) {
            try store.add(draft(name: "  \u{0}  "), at: 0)
        }
        #expect(throws: WriteError.invalid("ingredient")) {
            try store.add(draft(ingredientId: "not-in-content", name: "X"), at: 0)
        }
        #expect(throws: WriteError.invalid("quantity")) {
            try store.add(draft(quantity: 0), at: 0)
        }
        #expect(throws: WriteError.invalid("quantity")) {
            try store.add(draft(quantity: 100_000), at: 0)
        }
    }
}
