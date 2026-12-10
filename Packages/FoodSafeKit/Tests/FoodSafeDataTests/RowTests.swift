import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: rows")
struct RowTests {
    @Test("I-11 every field of a catalog row, a custom row, an estimate and an emoji note comes back equal")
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

    @Test("I-12 a decimal comes back with the digits it went in with", arguments: [
        ("0.01", 1), ("0.97", 97), ("1234.56", 123_456), ("99999.99", 9_999_999),
    ])
    func decimals(text: String, hundredths: Int) throws {
        let store = try makeStore()
        let value = try dec(text)
        let record = try store.add(draft(quantity: value), at: 0)
        #expect(record.row.quantity == value)
        let read = try store.stock().first { $0.id == record.id }
        #expect(read?.row.quantity == value)
        #expect(read?.row.quantity.description == text)
        let stored = try #require(try store.testContext.fetch(FetchDescriptor<StoredRow>()).first)
        #expect(stored.quantityHundredths == hundredths)
    }

    @Test("I-12 0.005 is stored as 0.01 and 0.004 is invalid")
    func halfUp() throws {
        let store = try makeStore()
        let record = try store.add(draft(quantity: try dec("0.005")), at: 0)
        #expect(record.row.quantity == DecimalSupport.ratio(1, 100))
        #expect(throws: WriteError.invalid("quantity")) {
            try store.add(draft(quantity: try dec("0.004")), at: 0)
        }
    }

    @Test("I-11 a catalog row shows the current catalog name, and the stored name when the ingredient left")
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

    @Test("I-15 an outcome keeps the name it had on the day")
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

    @Test("I-12 update renames a custom row, keeps a catalog name, and moves the starting quantity up only")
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

    @Test("I-11 update and remove of an unknown id throw notFound")
    func notFound() throws {
        let store = try makeStore()
        #expect(throws: WriteError.notFound) {
            try store.update(id: testUUID(99), draft())
        }
        #expect(throws: WriteError.notFound) {
            try store.remove(id: testUUID(99), kind: .delete, at: 0, today: someDay)
        }
    }

    @Test("I-11 add refuses a bad name, a bad ingredient and a bad quantity")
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

    @Test("I-11 a long or tab-bearing catalog name cannot make a row invisible")
    func longCatalogName() throws {
        let longName = String(repeating: "a", count: 70)
        let long = TestContent.ingredient("tomato", name: longName)
        let store = try makeStore(content: TestContent.bundle(ingredients: [long], recipes: []))
        let added = try store.add(draft(ingredientId: "tomato", name: longName), at: 0)
        #expect(try store.stock().count == 1)
        let stored = try #require(try store.testContext.fetch(FetchDescriptor<StoredRow>()).first)
        #expect(stored.name.unicodeScalars.count == StoreLimits.maxNameScalars)

        _ = try store.update(id: added.id, draft(ingredientId: "tomato", name: longName))
        #expect(try store.stock().count == 1)
        let afterUpdate = try #require(try store.testContext.fetch(FetchDescriptor<StoredRow>()).first)
        #expect(afterUpdate.name.unicodeScalars.count == StoreLimits.maxNameScalars)

        let tabbed = TestContent.ingredient("egg", name: "Egg\tName")
        let store2 = try makeStore(content: TestContent.bundle(ingredients: [tabbed], recipes: []))
        _ = try store2.add(draft(ingredientId: "egg", name: "Egg\tName"), at: 0)
        #expect(try store2.stock().count == 1)
        let stored2 = try #require(try store2.testContext.fetch(FetchDescriptor<StoredRow>()).first)
        #expect(stored2.name == "Egg Name")
    }

    @Test("I-15 an outcome's name is cleaned before it is written")
    func outcomeNameIsCleaned() throws {
        let longName = String(repeating: "b", count: 70)
        let ingredient = TestContent.ingredient("tomato", name: longName)
        let store = try makeStore(content: TestContent.bundle(ingredients: [ingredient], recipes: []))
        let added = try store.add(draft(ingredientId: "tomato", name: longName), at: 0)
        _ = try store.remove(id: added.id, kind: .usedUp, at: 1, today: someDay)
        let outcome = try #require(try store.testContext.fetch(FetchDescriptor<StoredOutcome>()).first)
        #expect(outcome.name.unicodeScalars.count == StoreLimits.maxNameScalars)
        #expect(StoredChecks.outcomeIsValid(outcome))
    }

    @Test("state.invalid an invalid argument sends state.invalid with the word of its check")
    func invalidEvents() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        #expect(throws: WriteError.invalid("quantity")) {
            try store.add(draft(quantity: 0), at: 0)
        }
        #expect(sink.events.map(\.code) == [.stateInvalid])
        #expect(sink.details == ["row"])

        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        #expect(throws: WriteError.invalid("step")) { try store.setStep(0, now: 0) }
        #expect(throws: WriteError.invalid("seconds")) {
            _ = try store.startTimer(step: 1, seconds: 0, now: 0)
        }
        #expect(throws: WriteError.invalid("minute")) {
            try store.setReminder(enabled: true, minute: 2_000)
        }
        #expect(throws: WriteError.invalid("recipe")) {
            try store.setSaved("Bad Id", true, at: 0)
        }
        let invalidDetails = sink.events.filter { $0.code == .stateInvalid }.map(\.detail)
        #expect(invalidDetails == ["row", "session", "timer", "settings", "saved"])
    }
}
